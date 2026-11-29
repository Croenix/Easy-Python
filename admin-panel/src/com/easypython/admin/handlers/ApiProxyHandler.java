package com.easypython.admin.handlers;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpHandler;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import com.easypython.admin.security.RateLimiter;
import com.easypython.admin.security.SessionManager;
import com.easypython.admin.service.SupabaseService;

public class ApiProxyHandler implements HttpHandler {
    @Override
    public void handle(HttpExchange exchange) throws IOException {
        String clientIp = exchange.getRemoteAddress().getAddress().getHostAddress();

        // 1. Rate Limiting Check
        if (!RateLimiter.isAllowed(clientIp)) {
            sendResponse(exchange, 429, "{\"error\":\"Too many requests. Rate limit exceeded.\"}");
            return;
        }

        // 2. Authentication Check via HttpOnly Session Cookie
        String sessionId = AuthHandler.getSessionIdFromCookie(exchange);
        SessionManager.AdminSession session = SessionManager.getSession(sessionId);

        if (session == null) {
            sendResponse(exchange, 401, "{\"error\":\"Unauthorized: Session expired or invalid.\"}");
            return;
        }

        String method = exchange.getRequestMethod();

        // 3. Anti-CSRF Token Enforcement on State-Changing HTTP Requests
        if ("POST".equalsIgnoreCase(method) || "PUT".equalsIgnoreCase(method) || 
            "PATCH".equalsIgnoreCase(method) || "DELETE".equalsIgnoreCase(method)) {
            String clientCsrfToken = exchange.getRequestHeaders().getFirst("X-CSRF-Token");
            if (clientCsrfToken == null || !clientCsrfToken.equals(session.getCsrfToken())) {
                sendResponse(exchange, 403, "{\"error\":\"Forbidden: Invalid or missing CSRF token.\"}");
                return;
            }
        }

        String path = exchange.getRequestURI().getPath();
        String query = exchange.getRequestURI().getQuery();

        // Handle Dashboard Stats calculation directly
        if ("/api/stats".equals(path) && "GET".equalsIgnoreCase(method)) {
            handleDashboardStats(exchange, session);
            return;
        }

        // Map API path to Supabase table
        String targetTable = mapPathToTable(path);
        if (targetTable == null) {
            sendResponse(exchange, 404, "{\"error\":\"Unknown API endpoint.\"}");
            return;
        }

        // Build Supabase PostgREST query
        String supabaseEndpoint = targetTable + (query != null ? "?" + query : "");

        try {
            InputStream is = exchange.getRequestBody();
            String requestBody = new String(is.readAllBytes(), StandardCharsets.UTF_8);

            HttpResponse<String> response = SupabaseService.executeRest(
                method,
                supabaseEndpoint,
                requestBody.isBlank() ? null : requestBody,
                session.getSupabaseAccessToken()
            );

            exchange.getResponseHeaders().set("Content-Type", "application/json; charset=UTF-8");
            sendResponse(exchange, response.statusCode(), response.body());

        } catch (Exception e) {
            sendResponse(exchange, 500, "{\"error\":\"Internal proxy error: " + escape(e.getMessage()) + "\"}");
        }
    }

    private void handleDashboardStats(HttpExchange exchange, SessionManager.AdminSession session) throws IOException {
        try {
            // Count students
            HttpResponse<String> studentsRes = SupabaseService.executeRest("GET", "profiles?select=count", null, session.getSupabaseAccessToken());
            // Count courses
            HttpResponse<String> coursesRes = SupabaseService.executeRest("GET", "courses?select=id,status", null, session.getSupabaseAccessToken());
            // Count lessons
            HttpResponse<String> lessonsRes = SupabaseService.executeRest("GET", "lessons?select=count", null, session.getSupabaseAccessToken());
            // Count quizzes
            HttpResponse<String> quizzesRes = SupabaseService.executeRest("GET", "quizzes?select=count", null, session.getSupabaseAccessToken());
            // Count enrollments
            HttpResponse<String> enrollmentsRes = SupabaseService.executeRest("GET", "enrollments?select=id,completed_at", null, session.getSupabaseAccessToken());

            String coursesBody = coursesRes.body();
            int totalCourses = countOccurrences(coursesBody, "\"id\"");
            int publishedCourses = countOccurrences(coursesBody, "\"status\":\"published\"");
            int draftCourses = countOccurrences(coursesBody, "\"status\":\"draft\"");

            String enrollmentsBody = enrollmentsRes.body();
            int totalEnrollments = countOccurrences(enrollmentsBody, "\"id\"");
            int completedEnrollments = countOccurrences(enrollmentsBody, "\"completed_at\":");

            int completionRate = totalEnrollments > 0 ? (completedEnrollments * 100) / totalEnrollments : 0;

            String jsonStats = String.format(
                "{\"totalStudents\":%d,\"totalCourses\":%d,\"publishedCourses\":%d,\"draftCourses\":%d,\"totalLessons\":%d,\"totalQuizzes\":%d,\"totalEnrollments\":%d,\"completionRate\":%d}",
                extractCount(studentsRes.body()),
                totalCourses,
                publishedCourses,
                draftCourses,
                extractCount(lessonsRes.body()),
                extractCount(quizzesRes.body()),
                totalEnrollments,
                completionRate
            );

            sendResponse(exchange, 200, jsonStats);
        } catch (Exception e) {
            sendResponse(exchange, 500, "{\"error\":\"Failed to aggregate dashboard statistics: " + escape(e.getMessage()) + "\"}");
        }
    }

    private String mapPathToTable(String path) {
        if (path.startsWith("/api/courses")) return "courses";
        if (path.startsWith("/api/categories")) return "categories";
        if (path.startsWith("/api/modules")) return "modules";
        if (path.startsWith("/api/lessons")) return "lessons";
        if (path.startsWith("/api/lesson_blocks")) return "lesson_blocks";
        if (path.startsWith("/api/lesson_resources")) return "lesson_resources";
        if (path.startsWith("/api/quizzes")) return "quizzes";
        if (path.startsWith("/api/questions")) return "questions";
        if (path.startsWith("/api/question_options")) return "question_options";
        if (path.startsWith("/api/students") || path.startsWith("/api/profiles")) return "profiles";
        if (path.startsWith("/api/enrollments")) return "enrollments";
        if (path.startsWith("/api/lesson_progress")) return "lesson_progress";
        if (path.startsWith("/api/certificates")) return "certificates";
        if (path.startsWith("/api/announcements")) return "announcements";
        if (path.startsWith("/api/quiz_attempts")) return "quiz_attempts";
        return null;
    }

    private static int extractCount(String body) {
        if (body == null) return 0;
        int idx = body.indexOf("\"count\":");
        if (idx != -1) {
            int start = idx + 8;
            int end = start;
            while (end < body.length() && Character.isDigit(body.charAt(end))) end++;
            try { return Integer.parseInt(body.substring(start, end)); } catch (Exception ignored) {}
        }
        return countOccurrences(body, "\"id\"");
    }

    private static int countOccurrences(String text, String sub) {
        if (text == null || sub == null || sub.isEmpty()) return 0;
        int count = 0, idx = 0;
        while ((idx = text.indexOf(sub, idx)) != -1) {
            count++;
            idx += sub.length();
        }
        return count;
    }

    private static void sendResponse(HttpExchange exchange, int statusCode, String response) throws IOException {
        byte[] bytes = (response != null ? response : "{}").getBytes(StandardCharsets.UTF_8);
        exchange.getResponseHeaders().set("Content-Type", "application/json; charset=UTF-8");
        exchange.sendResponseHeaders(statusCode, bytes.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(bytes);
        }
    }

    private static String escape(String s) {
        if (s == null) return "";
        return s.replace("\"", "\\\"").replace("\n", " ");
    }
}

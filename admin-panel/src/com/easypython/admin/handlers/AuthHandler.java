package com.easypython.admin.handlers;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpHandler;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import com.easypython.admin.config.AppConfig;
import com.easypython.admin.security.RateLimiter;
import com.easypython.admin.security.SessionManager;
import com.easypython.admin.service.SupabaseService;

public class AuthHandler implements HttpHandler {
    @Override
    public void handle(HttpExchange exchange) throws IOException {
        String path = exchange.getRequestURI().getPath();
        String method = exchange.getRequestMethod();
        String clientIp = exchange.getRemoteAddress().getAddress().getHostAddress();

        if ("/api/auth/login".equals(path) && "POST".equalsIgnoreCase(method)) {
            handleLogin(exchange, clientIp);
        } else if ("/api/auth/logout".equals(path) && "POST".equalsIgnoreCase(method)) {
            handleLogout(exchange);
        } else if ("/api/auth/me".equals(path) && "GET".equalsIgnoreCase(method)) {
            handleMe(exchange);
        } else {
            sendResponse(exchange, 404, "{\"error\":\"Not Found\"}");
        }
    }

    private void handleLogin(HttpExchange exchange, String clientIp) throws IOException {
        // Enforce brute-force rate limit
        if (!RateLimiter.isAuthAllowed(clientIp)) {
            sendResponse(exchange, 429, "{\"error\":\"Too many login attempts. Please wait a minute.\"}");
            return;
        }

        InputStream is = exchange.getRequestBody();
        String body = new String(is.readAllBytes(), StandardCharsets.UTF_8);

        String email = extractJson(body, "email");
        String password = extractJson(body, "password");

        if (email == null || password == null || email.isBlank() || password.isBlank()) {
            sendResponse(exchange, 400, "{\"error\":\"Email and password are required.\"}");
            return;
        }

        SupabaseService.AuthResult authResult = SupabaseService.authenticateAdmin(email, password);

        if (!authResult.success) {
            sendResponse(exchange, 401, String.format("{\"error\":\"%s\"}", escape(authResult.errorMessage)));
            return;
        }

        // Create secure session
        SessionManager.AdminSession session = SessionManager.createSession(
            authResult.userId,
            authResult.email,
            authResult.role,
            authResult.accessToken
        );

        // Set HttpOnly, Secure, SameSite=Strict session cookie
        String cookieHeader = String.format("%s=%s; Path=/; HttpOnly; SameSite=Strict; Max-Age=%d",
            AppConfig.SESSION_COOKIE_NAME, session.getSessionId(), AppConfig.SESSION_EXPIRATION_MS / 1000);
        exchange.getResponseHeaders().add("Set-Cookie", cookieHeader);

        String responseJson = String.format(
            "{\"success\":true,\"user\":{\"id\":\"%s\",\"email\":\"%s\",\"role\":\"%s\"},\"csrfToken\":\"%s\"}",
            session.getUserId(), session.getEmail(), session.getRole(), session.getCsrfToken()
        );

        sendResponse(exchange, 200, responseJson);
    }

    private void handleLogout(HttpExchange exchange) throws IOException {
        String sessionId = getSessionIdFromCookie(exchange);
        if (sessionId != null) {
            SessionManager.invalidateSession(sessionId);
        }

        // Clear cookie
        String cookieHeader = String.format("%s=deleted; Path=/; HttpOnly; SameSite=Strict; Max-Age=0",
            AppConfig.SESSION_COOKIE_NAME);
        exchange.getResponseHeaders().add("Set-Cookie", cookieHeader);

        sendResponse(exchange, 200, "{\"success\":true,\"message\":\"Logged out.\"}");
    }

    private void handleMe(HttpExchange exchange) throws IOException {
        String sessionId = getSessionIdFromCookie(exchange);
        SessionManager.AdminSession session = SessionManager.getSession(sessionId);

        if (session == null) {
            sendResponse(exchange, 401, "{\"authenticated\":false}");
            return;
        }

        String responseJson = String.format(
            "{\"authenticated\":true,\"user\":{\"id\":\"%s\",\"email\":\"%s\",\"role\":\"%s\"},\"csrfToken\":\"%s\"}",
            session.getUserId(), session.getEmail(), session.getRole(), session.getCsrfToken()
        );

        sendResponse(exchange, 200, responseJson);
    }

    public static String getSessionIdFromCookie(HttpExchange exchange) {
        String cookieHeader = exchange.getRequestHeaders().getFirst("Cookie");
        if (cookieHeader == null) return null;

        String[] cookies = cookieHeader.split(";");
        for (String c : cookies) {
            String[] parts = c.trim().split("=");
            if (parts.length == 2 && AppConfig.SESSION_COOKIE_NAME.equals(parts[0])) {
                return parts[1];
            }
        }
        return null;
    }

    private static void sendResponse(HttpExchange exchange, int statusCode, String response) throws IOException {
        byte[] bytes = response.getBytes(StandardCharsets.UTF_8);
        exchange.getResponseHeaders().set("Content-Type", "application/json; charset=UTF-8");
        exchange.sendResponseHeaders(statusCode, bytes.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(bytes);
        }
    }

    private static String extractJson(String json, String key) {
        String pattern = "\"" + key + "\":\"";
        int idx = json.indexOf(pattern);
        if (idx == -1) return null;
        int start = idx + pattern.length();
        int end = json.indexOf("\"", start);
        if (end == -1) return null;
        return json.substring(start, end);
    }

    private static String escape(String s) {
        if (s == null) return "";
        return s.replace("\"", "\\\"");
    }
}

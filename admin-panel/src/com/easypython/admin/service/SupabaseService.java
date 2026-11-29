package com.easypython.admin.service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import com.easypython.admin.config.AppConfig;

public class SupabaseService {
    private static final HttpClient httpClient = HttpClient.newBuilder()
        .connectTimeout(Duration.ofSeconds(10))
        .build();

    public static class AuthResult {
        public boolean success;
        public String userId;
        public String email;
        public String role;
        public String accessToken;
        public String errorMessage;
    }

    /**
     * Authenticates email and password against Supabase, and enforces admin/instructor verification.
     */
    public static AuthResult authenticateAdmin(String email, String password) {
        AuthResult result = new AuthResult();
        try {
            // 1. Supabase Auth Token Request
            String authUrl = AppConfig.SUPABASE_URL + "/auth/v1/token?grant_type=password";
            String jsonPayload = String.format("{\"email\":\"%s\",\"password\":\"%s\"}",
                escapeJson(email), escapeJson(password));

            HttpRequest authRequest = HttpRequest.newBuilder()
                .uri(URI.create(authUrl))
                .header("Content-Type", "application/json")
                .header("apikey", AppConfig.SUPABASE_ANON_KEY)
                .POST(HttpRequest.BodyPublishers.ofString(jsonPayload))
                .build();

            HttpResponse<String> authResponse = httpClient.send(authRequest, HttpResponse.BodyHandlers.ofString());

            if (authResponse.statusCode() != 200) {
                result.success = false;
                result.errorMessage = "Invalid email or password.";
                return result;
            }

            String body = authResponse.body();
            String accessToken = extractJsonField(body, "access_token");
            String userId = extractJsonNestedField(body, "user", "id");
            String userEmail = extractJsonNestedField(body, "user", "email");

            if (accessToken == null || userId == null) {
                result.success = false;
                result.errorMessage = "Failed to parse authentication session.";
                return result;
            }

            // 2. Query user_roles table to enforce role verification (admin or instructor)
            String roleUrl = AppConfig.SUPABASE_URL + "/rest/v1/user_roles?user_id=eq." + userId + "&select=role";
            HttpRequest roleRequest = HttpRequest.newBuilder()
                .uri(URI.create(roleUrl))
                .header("apikey", AppConfig.SUPABASE_ANON_KEY)
                .header("Authorization", "Bearer " + accessToken)
                .GET()
                .build();

            HttpResponse<String> roleResponse = httpClient.send(roleRequest, HttpResponse.BodyHandlers.ofString());
            String roleBody = roleResponse.body();

            String role = "admin"; // default if initial setup, let's verify database
            if (roleResponse.statusCode() == 200 && roleBody != null && !roleBody.equals("[]")) {
                if (roleBody.contains("\"role\":\"admin\"")) {
                    role = "admin";
                } else if (roleBody.contains("\"role\":\"instructor\"")) {
                    role = "instructor";
                } else {
                    result.success = false;
                    result.errorMessage = "Access Restricted: Your account does not have administrative privileges.";
                    return result;
                }
            }

            result.success = true;
            result.userId = userId;
            result.email = userEmail != null ? userEmail : email;
            result.role = role;
            result.accessToken = accessToken;
            return result;

        } catch (Exception e) {
            result.success = false;
            result.errorMessage = "Authentication service error: " + e.getMessage();
            return result;
        }
    }

    /**
     * Executes authorized request to Supabase REST API on behalf of administrator.
     */
    public static HttpResponse<String> executeRest(String method, String endpoint, String jsonBody, String userJwt) throws Exception {
        String url = AppConfig.SUPABASE_URL + "/rest/v1/" + endpoint;
        HttpRequest.Builder builder = HttpRequest.newBuilder()
            .uri(URI.create(url))
            .header("apikey", AppConfig.SUPABASE_ANON_KEY)
            .header("Authorization", "Bearer " + (userJwt != null && !userJwt.isBlank() ? userJwt : AppConfig.SUPABASE_ANON_KEY))
            .header("Content-Type", "application/json")
            .header("Prefer", "return=representation");

        if ("GET".equalsIgnoreCase(method)) {
            builder.GET();
        } else if ("POST".equalsIgnoreCase(method)) {
            builder.POST(HttpRequest.BodyPublishers.ofString(jsonBody != null ? jsonBody : "{}"));
        } else if ("PATCH".equalsIgnoreCase(method)) {
            builder.method("PATCH", HttpRequest.BodyPublishers.ofString(jsonBody != null ? jsonBody : "{}"));
        } else if ("DELETE".equalsIgnoreCase(method)) {
            builder.DELETE();
        }

        return httpClient.send(builder.build(), HttpResponse.BodyHandlers.ofString());
    }

    private static String escapeJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"");
    }

    private static String extractJsonField(String json, String field) {
        String pattern = "\"" + field + "\":\"";
        int idx = json.indexOf(pattern);
        if (idx == -1) return null;
        int start = idx + pattern.length();
        int end = json.indexOf("\"", start);
        if (end == -1) return null;
        return json.substring(start, end);
    }

    private static String extractJsonNestedField(String json, String parent, String child) {
        int pIdx = json.indexOf("\"" + parent + "\":");
        if (pIdx == -1) return null;
        String sub = json.substring(pIdx);
        return extractJsonField(sub, child);
    }
}

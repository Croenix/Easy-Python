package com.easypython.admin.security;

import java.security.SecureRandom;
import java.util.Base64;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import com.easypython.admin.config.AppConfig;

public class SessionManager {
    private static final SecureRandom secureRandom = new SecureRandom();
    private static final Map<String, AdminSession> activeSessions = new ConcurrentHashMap<>();

    public static class AdminSession {
        private final String sessionId;
        private final String userId;
        private final String email;
        private final String role;
        private final String csrfToken;
        private final String supabaseAccessToken;
        private long lastAccessedTime;

        public AdminSession(String sessionId, String userId, String email, String role, String csrfToken, String supabaseAccessToken) {
            this.sessionId = sessionId;
            this.userId = userId;
            this.email = email;
            this.role = role;
            this.csrfToken = csrfToken;
            this.supabaseAccessToken = supabaseAccessToken;
            this.lastAccessedTime = System.currentTimeMillis();
        }

        public String getSessionId() { return sessionId; }
        public String getUserId() { return userId; }
        public String getEmail() { return email; }
        public String getRole() { return role; }
        public String getCsrfToken() { return csrfToken; }
        public String getSupabaseAccessToken() { return supabaseAccessToken; }
        public long getLastAccessedTime() { return lastAccessedTime; }

        public void touch() {
            this.lastAccessedTime = System.currentTimeMillis();
        }

        public boolean isExpired() {
            return (System.currentTimeMillis() - lastAccessedTime) > AppConfig.SESSION_EXPIRATION_MS;
        }
    }

    public static AdminSession createSession(String userId, String email, String role, String supabaseAccessToken) {
        byte[] sessionBytes = new byte[32];
        secureRandom.nextBytes(sessionBytes);
        String sessionId = Base64.getUrlEncoder().withoutPadding().encodeToString(sessionBytes);

        byte[] csrfBytes = new byte[32];
        secureRandom.nextBytes(csrfBytes);
        String csrfToken = Base64.getUrlEncoder().withoutPadding().encodeToString(csrfBytes);

        AdminSession session = new AdminSession(sessionId, userId, email, role, csrfToken, supabaseAccessToken);
        activeSessions.put(sessionId, session);
        cleanExpiredSessions();
        return session;
    }

    public static AdminSession getSession(String sessionId) {
        if (sessionId == null || sessionId.isBlank()) return null;
        AdminSession session = activeSessions.get(sessionId);
        if (session != null) {
            if (session.isExpired()) {
                activeSessions.remove(sessionId);
                return null;
            }
            session.touch();
        }
        return session;
    }

    public static void invalidateSession(String sessionId) {
        if (sessionId != null) {
            activeSessions.remove(sessionId);
        }
    }

    private static void cleanExpiredSessions() {
        activeSessions.entrySet().removeIf(entry -> entry.getValue().isExpired());
    }
}

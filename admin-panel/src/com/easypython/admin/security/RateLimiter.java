package com.easypython.admin.security;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import com.easypython.admin.config.AppConfig;

public class RateLimiter {
    private static final Map<String, RequestCounter> counters = new ConcurrentHashMap<>();

    private static class RequestCounter {
        long windowStart;
        int count;

        RequestCounter() {
            this.windowStart = System.currentTimeMillis();
            this.count = 1;
        }

        synchronized boolean allowRequest(int maxRequests, long windowMs) {
            long now = System.currentTimeMillis();
            if (now - windowStart > windowMs) {
                windowStart = now;
                count = 1;
                return true;
            }
            if (count < maxRequests) {
                count++;
                return true;
            }
            return false;
        }
    }

    public static boolean isAllowed(String clientIp) {
        RequestCounter counter = counters.computeIfAbsent(clientIp, k -> new RequestCounter());
        return counter.allowRequest(AppConfig.RATE_LIMIT_MAX_REQUESTS, AppConfig.RATE_LIMIT_WINDOW_MS);
    }

    public static boolean isAuthAllowed(String clientIp) {
        // Stricter rate limit for authentication (e.g. 10 attempts per minute)
        String key = "auth:" + clientIp;
        RequestCounter counter = counters.computeIfAbsent(key, k -> new RequestCounter());
        return counter.allowRequest(10, AppConfig.RATE_LIMIT_WINDOW_MS);
    }
}

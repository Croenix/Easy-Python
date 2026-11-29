package com.easypython.admin.security;

import com.sun.net.httpserver.Filter;
import com.sun.net.httpserver.HttpExchange;
import java.io.IOException;

public class SecurityHeadersFilter extends Filter {
    @Override
    public void doFilter(HttpExchange exchange, Chain chain) throws IOException {
        var headers = exchange.getResponseHeaders();

        // 1. Content Security Policy (CSP)
        headers.set("Content-Security-Policy",
            "default-src 'self'; " +
            "script-src 'self' 'unsafe-inline' https://cdn.jsdelivr.net; " +
            "style-src 'self' 'unsafe-inline' https://fonts.googleapis.com https://cdn.jsdelivr.net; " +
            "font-src 'self' https://fonts.gstatic.com; " +
            "img-src 'self' data: https:; " +
            "connect-src 'self' https://kitfziukeqwepsdgksnn.supabase.co; " +
            "frame-ancestors 'none';"
        );

        // 2. Anti-clickjacking
        headers.set("X-Frame-Options", "DENY");

        // 3. MIME sniffing protection
        headers.set("X-Content-Type-Options", "nosniff");

        // 4. XSS protection filter
        headers.set("X-XSS-Protection", "1; mode=block");

        // 5. Referrer Policy
        headers.set("Referrer-Policy", "strict-origin-when-cross-origin");

        // 6. Strict Transport Security (HSTS)
        headers.set("Strict-Transport-Security", "max-age=31536000; includeSubDomains");

        // 7. Permissions Policy
        headers.set("Permissions-Policy", "geolocation=(), camera=(), microphone=(), payment=()");

        chain.doFilter(exchange);
    }

    @Override
    public String description() {
        return "Enforces comprehensive HTTP security headers";
    }
}

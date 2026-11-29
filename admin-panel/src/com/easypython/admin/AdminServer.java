package com.easypython.admin;

import com.sun.net.httpserver.HttpContext;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.util.concurrent.Executors;
import com.easypython.admin.config.AppConfig;
import com.easypython.admin.handlers.ApiProxyHandler;
import com.easypython.admin.handlers.AuthHandler;
import com.easypython.admin.handlers.StaticFileHandler;
import com.easypython.admin.security.SecurityHeadersFilter;

public class AdminServer {
    public static void main(String[] args) {
        try {
            int port = AppConfig.PORT;
            HttpServer server = HttpServer.create(new InetSocketAddress("0.0.0.0", port), 0);

            SecurityHeadersFilter securityFilter = new SecurityHeadersFilter();

            // 1. Auth Handlers
            HttpContext authContext = server.createContext("/api/auth", new AuthHandler());
            authContext.getFilters().add(securityFilter);

            // 2. Secured API Proxy Handlers
            HttpContext apiContext = server.createContext("/api", new ApiProxyHandler());
            apiContext.getFilters().add(securityFilter);

            // 3. Static Web Content Handler
            String webRoot = "web";
            if (!new java.io.File(webRoot).exists()) {
                webRoot = "admin-panel/web";
            }
            if (!new java.io.File(webRoot).exists()) {
                webRoot = "easy-python-admin-java/web";
            }
            if (!new java.io.File(webRoot).exists()) {
                webRoot = System.getProperty("user.dir") + "/web";
            }
            HttpContext staticContext = server.createContext("/", new StaticFileHandler(webRoot));
            staticContext.getFilters().add(securityFilter);

            // Use virtual threads or thread pool for high concurrent performance
            server.setExecutor(Executors.newFixedThreadPool(16));
            server.start();

            System.out.println("==============================================================");
            System.out.println("  EASY PYTHON ADMIN SERVER (Java 17 + Maximum Security)");
            System.out.println("==============================================================");
            System.out.println("  Status: RUNNING");
            System.out.println("  Listening on: http://localhost:" + port);
            System.out.println("  Supabase Backend: " + AppConfig.SUPABASE_URL);
            System.out.println("  Security Controls Active:");
            System.out.println("   [+] Content-Security-Policy (CSP) Enabled");
            System.out.println("   [+] Anti-CSRF Token Validation Enabled (POST/PUT/DELETE)");
            System.out.println("   [+] Secure HttpOnly SameSite=Strict Cookies Active");
            System.out.println("   [+] Brute-Force Rate Limiting Active");
            System.out.println("   [+] Anti-Clickjacking (X-Frame-Options: DENY) Active");
            System.out.println("   [+] MIME Sniffing Protection (nosniff) Active");
            System.out.println("   [+] Path Traversal Guard Active");
            System.out.println("==============================================================");

        } catch (Exception e) {
            System.err.println("Failed to start Easy Python Admin Server: " + e.getMessage());
            e.printStackTrace();
        }
    }
}

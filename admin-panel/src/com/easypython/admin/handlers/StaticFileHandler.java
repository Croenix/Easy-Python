package com.easypython.admin.handlers;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpHandler;
import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.nio.file.Path;
import java.nio.file.Paths;

public class StaticFileHandler implements HttpHandler {
    private final File webRoot;

    public StaticFileHandler(String webRootPath) {
        this.webRoot = new File(webRootPath).getAbsoluteFile();
    }

    @Override
    public void handle(HttpExchange exchange) throws IOException {
        String path = exchange.getRequestURI().getPath();

        if (path == null || path.equals("/") || path.isBlank()) {
            path = "/index.html";
        }

        File targetFile = new File(webRoot, path.substring(1)).getAbsoluteFile();

        // Path Traversal Security Verification
        if (!targetFile.toPath().normalize().startsWith(webRoot.toPath().normalize())) {
            sendError(exchange, 403, "Forbidden");
            return;
        }

        // Single-Page Application (SPA) fallback to index.html if file doesn't exist and has no extension
        if (!targetFile.exists() || targetFile.isDirectory()) {
            if (!path.contains(".")) {
                targetFile = new File(webRoot, "index.html");
            } else {
                sendError(exchange, 404, "File Not Found");
                return;
            }
        }

        String mimeType = getMimeType(targetFile.getName());
        exchange.getResponseHeaders().set("Content-Type", mimeType);
        exchange.getResponseHeaders().set("Cache-Control", "no-cache, must-revalidate");

        exchange.sendResponseHeaders(200, targetFile.length());
        try (FileInputStream fis = new FileInputStream(targetFile);
             OutputStream os = exchange.getResponseBody()) {
            fis.transferTo(os);
        }
    }

    private void sendError(HttpExchange exchange, int statusCode, String message) throws IOException {
        byte[] bytes = message.getBytes();
        exchange.getResponseHeaders().set("Content-Type", "text/plain");
        exchange.sendResponseHeaders(statusCode, bytes.length);
        try (OutputStream os = exchange.getResponseBody()) {
            os.write(bytes);
        }
    }

    private String getMimeType(String filename) {
        String lower = filename.toLowerCase();
        if (lower.endsWith(".html") || lower.endsWith(".htm")) return "text/html; charset=UTF-8";
        if (lower.endsWith(".css")) return "text/css; charset=UTF-8";
        if (lower.endsWith(".js")) return "application/javascript; charset=UTF-8";
        if (lower.endsWith(".json")) return "application/json; charset=UTF-8";
        if (lower.endsWith(".png")) return "image/png";
        if (lower.endsWith(".jpg") || lower.endsWith(".jpeg")) return "image/jpeg";
        if (lower.endsWith(".svg")) return "image/svg+xml";
        if (lower.endsWith(".ico")) return "image/x-icon";
        if (lower.endsWith(".woff2")) return "font/woff2";
        return "application/octet-stream";
    }
}

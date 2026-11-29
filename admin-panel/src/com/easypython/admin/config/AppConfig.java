package com.easypython.admin.config;

public class AppConfig {
    public static final int PORT = 8085;
    public static final String SUPABASE_URL = System.getenv().getOrDefault("SUPABASE_URL", "https://kitfziukeqwepsdgksnn.supabase.co");
    public static final String SUPABASE_ANON_KEY = System.getenv().getOrDefault("SUPABASE_ANON_KEY", "sb_publishable_duDkyOFT1KjmUWUECI-wDw_Rw-aycKS");
    public static final String SESSION_COOKIE_NAME = "EP_ADMIN_SESSION";
    public static final long SESSION_EXPIRATION_MS = 4 * 60 * 60 * 1000L; // 4 hours
    public static final int RATE_LIMIT_MAX_REQUESTS = 60; // 60 requests
    public static final long RATE_LIMIT_WINDOW_MS = 60 * 1000L; // per minute
}

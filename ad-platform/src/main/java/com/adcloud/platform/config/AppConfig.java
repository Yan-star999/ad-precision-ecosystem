package com.adcloud.platform.config;

import java.io.IOException;
import java.io.InputStream;
import java.util.Properties;

/**
 * 读取 classpath 下的 application.properties。
 * 同名系统属性或大写环境变量优先，例如 db.password -> DB_PASSWORD。
 */
public final class AppConfig {

    private static final Properties PROPS = new Properties();

    static {
        try (InputStream in = AppConfig.class.getClassLoader().getResourceAsStream("application.properties")) {
            if (in != null) {
                PROPS.load(in);
            }
        } catch (IOException e) {
            throw new ExceptionInInitializerError("无法读取 application.properties: " + e.getMessage());
        }
    }

    private AppConfig() {
    }

    public static String get(String key) {
        String sys = System.getProperty(key);
        if (sys != null && !sys.trim().isEmpty()) {
            return sys.trim();
        }
        String envKey = key.toUpperCase().replace('.', '_').replace('-', '_');
        String env = System.getenv(envKey);
        if (env != null && !env.trim().isEmpty()) {
            return env.trim();
        }
        return PROPS.getProperty(key, "").trim();
    }

    public static int getInt(String key, int defaultValue) {
        try {
            return Integer.parseInt(get(key));
        } catch (Exception e) {
            return defaultValue;
        }
    }
}

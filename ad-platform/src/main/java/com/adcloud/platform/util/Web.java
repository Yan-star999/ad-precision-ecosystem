package com.adcloud.platform.util;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;

public final class Web {

    private Web() {
    }

    public static String param(HttpServletRequest request, String name) {
        String value = request.getParameter(name);
        return value == null ? "" : value.trim();
    }

    public static int intParam(HttpServletRequest request, String name, int defaultValue) {
        try {
            return Integer.parseInt(param(request, name));
        } catch (Exception e) {
            return defaultValue;
        }
    }

    public static long longParam(HttpServletRequest request, String name, long defaultValue) {
        try {
            return Long.parseLong(param(request, name));
        } catch (Exception e) {
            return defaultValue;
        }
    }

    public static BigDecimal decimalParam(HttpServletRequest request, String name) {
        try {
            return new BigDecimal(param(request, name));
        } catch (Exception e) {
            return null;
        }
    }

    public static void flash(HttpServletRequest request, String type, String message) {
        request.getSession().setAttribute("flashType", type);
        request.getSession().setAttribute("flash", message);
    }

    public static void redirect(HttpServletResponse response, String location) throws IOException {
        response.sendRedirect(location);
    }

    /**
     * 仅允许跳转到本站相对路径，避免登录后的开放重定向。
     */
    public static String safeNext(String next, String contextPath, String fallback) {
        if (next == null || next.isEmpty()) {
            return contextPath + fallback;
        }
        if (!next.startsWith("/") || next.startsWith("//") || next.contains("://") || next.contains("\r") || next.contains("\n")) {
            return contextPath + fallback;
        }
        if (!next.startsWith(contextPath + "/") && !next.equals(contextPath)) {
            return contextPath + fallback;
        }
        return next;
    }
}

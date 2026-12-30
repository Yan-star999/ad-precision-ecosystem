package com.adcloud.platform.web;

import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.Map;

/**
 * 平台三类角色后台的登录与角色校验。
 */
@WebFilter(urlPatterns = {"/admin/*", "/advertiser/*", "/provider/*"})
public class WebAuthFilter implements Filter {

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;
        String path = req.getRequestURI().substring(req.getContextPath().length());
        String requiredRole = path.startsWith("/admin") ? "ADMIN" : path.startsWith("/advertiser") ? "ADVERTISER" : "SLOT_PROVIDER";
        HttpSession session = req.getSession(false);
        Object user = session == null ? null : session.getAttribute("loginUser");
        boolean allowed = false;
        if (user instanceof Map<?, ?> map) {
            allowed = requiredRole.equals(map.get("role"));
        }
        if (!allowed) {
            String roleParam = switch (requiredRole) {
                case "ADMIN" -> "ADMIN";
                case "ADVERTISER" -> "ADVERTISER";
                default -> "SLOT_PROVIDER";
            };
            String nextPath = req.getRequestURI();
            if (req.getQueryString() != null && !req.getQueryString().isEmpty()) {
                nextPath += "?" + req.getQueryString();
            }
            String next = URLEncoder.encode(nextPath, StandardCharsets.UTF_8);
            resp.sendRedirect(req.getContextPath() + "/login?role=" + roleParam + "&next=" + next);
            return;
        }
        chain.doFilter(request, response);
    }
}

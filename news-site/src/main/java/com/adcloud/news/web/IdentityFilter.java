package com.adcloud.news.web;

import com.adcloud.common.config.AppConfig;
import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

/**
 * 媒体站访客身份：从 ?uid=... 或本地 Cookie 读取跨站访客标识，
 * 广告请求时原样带给广告平台。uid 本身不包含后台数据，只是一个匿名用户标识。
 */
@WebFilter(urlPatterns = "/*")
public class IdentityFilter implements Filter {

    private static final String COOKIE_NAME = "news_uid";

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;
        String path = req.getRequestURI().substring(req.getContextPath().length());
        req.setAttribute("platformBase", AppConfig.get("platform.base-url"));
        if (path.startsWith("/assets/") || path.startsWith("/api/") || path.equals("/go")) {
            chain.doFilter(request, response);
            return;
        }
        String uid = valid(req.getParameter("uid")) ? req.getParameter("uid").trim() : null;
        if (uid != null) {
            Cookie cookie = new Cookie(COOKIE_NAME, uid);
            cookie.setPath(req.getContextPath().isEmpty() ? "/" : req.getContextPath());
            cookie.setMaxAge(30 * 24 * 3600);
            cookie.setHttpOnly(true);
            resp.addCookie(cookie);
        } else {
            Cookie[] cookies = req.getCookies();
            if (cookies != null) {
                for (Cookie cookie : cookies) {
                    if (COOKIE_NAME.equals(cookie.getName()) && valid(cookie.getValue())) {
                        uid = cookie.getValue();
                        break;
                    }
                }
            }
        }
        req.setAttribute("currentUid", uid == null ? "" : uid);
        chain.doFilter(request, response);
    }

    private boolean valid(String uid) {
        return uid != null && uid.trim().matches("[A-Za-z0-9_.@\\-]{1,64}");
    }
}

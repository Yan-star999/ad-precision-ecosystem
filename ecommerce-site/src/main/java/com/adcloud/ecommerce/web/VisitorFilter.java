package com.adcloud.ecommerce.web;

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
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.HexFormat;
import java.util.Map;

/**
 * 为每个访客建立跨站身份标识：登录用户使用 passport_key，匿名用户使用访客 Cookie。
 * 该标识会随“去媒体看精准广告”的链接传给媒体网站，媒体再带着它向广告平台请求广告。
 */
@WebFilter(urlPatterns = "/*")
public class VisitorFilter implements Filter {

    private static final String COOKIE_NAME = "ec_visitor";

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;
        String path = req.getRequestURI().substring(req.getContextPath().length());
        if (path.startsWith("/assets/")) {
            chain.doFilter(request, response);
            return;
        }
        HttpSession session = req.getSession(false);
        @SuppressWarnings("unchecked")
        Map<String, Object> shopper = session == null ? null : (Map<String, Object>) session.getAttribute("shopper");
        String identityKey = null;
        if (shopper != null && shopper.get("passport_key") != null) {
            identityKey = String.valueOf(shopper.get("passport_key"));
        }
        if (identityKey == null || identityKey.isBlank()) {
            Cookie visitor = findCookie(req);
            if (visitor != null && validVisitor(visitor.getValue())) {
                identityKey = visitor.getValue();
            } else {
                identityKey = "guest-" + randomHex(6);
                Cookie cookie = new Cookie(COOKIE_NAME, identityKey);
                cookie.setPath(req.getContextPath().isEmpty() ? "/" : req.getContextPath());
                cookie.setMaxAge(30 * 24 * 3600);
                cookie.setHttpOnly(true);
                resp.addCookie(cookie);
            }
        }
        req.setAttribute("visitorKey", identityKey);
        req.setAttribute("currentShopper", shopper);
        req.setAttribute("previewNews", previewUrl(req, "media.news.context", identityKey));
        req.setAttribute("previewFeed", previewUrl(req, "media.feed.context", identityKey));
        req.setAttribute("previewVideo", previewUrl(req, "media.video.context", identityKey));
        chain.doFilter(request, response);
    }

    private Cookie findCookie(HttpServletRequest request) {
        Cookie[] cookies = request.getCookies();
        if (cookies == null) {
            return null;
        }
        for (Cookie c : cookies) {
            if (COOKIE_NAME.equals(c.getName())) {
                return c;
            }
        }
        return null;
    }

    private boolean validVisitor(String value) {
        return value != null && value.matches("[A-Za-z0-9_.@\\-]{1,64}");
    }

    private String previewUrl(HttpServletRequest request, String contextKey, String identityKey) {
        String context = AppConfig.get(contextKey);
        if (context.isEmpty()) {
            return "";
        }
        if (!context.startsWith("/")) {
            context = "/" + context;
        }
        String scheme = request.getScheme();
        int port = request.getServerPort();
        String portPart = (("http".equals(scheme) && port == 80) || ("https".equals(scheme) && port == 443)) ? "" : ":" + port;
        String base = scheme + "://" + request.getServerName() + portPart + context;
        return base + "/?uid=" + URLEncoder.encode(identityKey, StandardCharsets.UTF_8);
    }

    private String randomHex(int bytes) {
        byte[] buf = new byte[bytes];
        new SecureRandom().nextBytes(buf);
        return HexFormat.of().formatHex(buf);
    }
}

package com.adcloud.ecommerce.web;

import com.adcloud.common.config.AppConfig;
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

/**
 * 商家中心登录校验。
 */
@WebFilter(urlPatterns = {"/merchant", "/merchant/*"})
public class MerchantAuthFilter implements Filter {

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;
        req.setAttribute("platformBase", AppConfig.get("platform.base-url"));
        String path = req.getRequestURI().substring(req.getContextPath().length());
        if (path.equals("/merchant/login")) {
            chain.doFilter(request, response);
            return;
        }
        HttpSession session = req.getSession(false);
        Object merchant = session == null ? null : session.getAttribute("merchant");
        if (merchant == null) {
            String next = URLEncoder.encode(req.getRequestURI(), StandardCharsets.UTF_8);
            resp.sendRedirect(req.getContextPath() + "/merchant/login?next=" + next);
            return;
        }
        chain.doFilter(request, response);
    }
}

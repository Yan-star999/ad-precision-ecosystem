package com.adcloud.ecommerce.web;

import com.adcloud.common.db.Db;
import com.adcloud.common.util.PasswordUtil;
import com.adcloud.common.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.Map;

@WebServlet("/merchant/login")
public class MerchantLoginServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setAttribute("next", request.getParameter("next"));
        request.setAttribute("pageTitle", "商家登录");
        request.getRequestDispatcher("/WEB-INF/jsp/merchant-login.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String username = Web.param(request, "username");
        String password = request.getParameter("password");
        String next = request.getParameter("next");
        Map<String, Object> merchant = Db.queryOne("SELECT * FROM merchant WHERE username=? AND status='ACTIVE'", username);
        if (merchant == null || !PasswordUtil.verify(password, String.valueOf(merchant.get("password_hash")))) {
            request.setAttribute("loginError", "账号或密码错误，或商家已停用");
            request.setAttribute("username", username);
            request.setAttribute("next", next);
            request.setAttribute("pageTitle", "商家登录");
            request.getRequestDispatcher("/WEB-INF/jsp/merchant-login.jsp").forward(request, response);
            return;
        }
        HttpSession session = request.getSession(true);
        Map<String, Object> login = new LinkedHashMap<>();
        login.put("id", merchant.get("id"));
        login.put("username", merchant.get("username"));
        login.put("shop_name", merchant.get("shop_name"));
        login.put("contact_name", merchant.get("contact_name"));
        login.put("brand_color", merchant.get("brand_color"));
        session.setAttribute("merchant", login);
        session.setMaxInactiveInterval(60 * 60);
        response.sendRedirect(Web.safeNext(next, request.getContextPath(), "/merchant"));
    }
}

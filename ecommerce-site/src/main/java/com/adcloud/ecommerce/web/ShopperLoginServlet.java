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

@WebServlet("/login")
public class ShopperLoginServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setAttribute("next", request.getParameter("next"));
        request.setAttribute("pageTitle", "用户登录");
        request.getRequestDispatcher("/WEB-INF/jsp/login.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String username = Web.param(request, "username");
        String password = request.getParameter("password");
        String next = request.getParameter("next");
        Map<String, Object> shopper = Db.queryOne("SELECT * FROM shopper WHERE username=?", username);
        if (shopper == null || !PasswordUtil.verify(password, String.valueOf(shopper.get("password_hash")))) {
            request.setAttribute("loginError", "账号或密码错误");
            request.setAttribute("username", username);
            request.setAttribute("next", next);
            request.setAttribute("pageTitle", "用户登录");
            request.getRequestDispatcher("/WEB-INF/jsp/login.jsp").forward(request, response);
            return;
        }
        HttpSession session = request.getSession(true);
        Map<String, Object> login = new LinkedHashMap<>();
        login.put("id", shopper.get("id"));
        login.put("username", shopper.get("username"));
        login.put("display_name", shopper.get("display_name"));
        login.put("passport_key", shopper.get("passport_key"));
        session.setAttribute("shopper", login);
        session.setMaxInactiveInterval(60 * 60);
        Web.flash(request, "success", "欢迎回来，" + shopper.get("display_name") + "，你的浏览会以专属身份同步到广告平台");
        response.sendRedirect(Web.safeNext(next, request.getContextPath(), "/"));
    }
}

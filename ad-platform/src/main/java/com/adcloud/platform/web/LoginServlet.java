package com.adcloud.platform.web;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.util.PasswordUtil;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/login")
public class LoginServlet extends HttpServlet {

    private static final List<String> ROLES = Arrays.asList("ADMIN", "ADVERTISER", "SLOT_PROVIDER");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String role = normalizeRole(request.getParameter("role"));
        request.setAttribute("role", role);
        request.setAttribute("next", request.getParameter("next"));
        request.getRequestDispatcher("/WEB-INF/jsp/login.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String role = normalizeRole(request.getParameter("role"));
        String username = Web.param(request, "username");
        String password = request.getParameter("password");
        String next = request.getParameter("next");
        request.setAttribute("role", role);
        request.setAttribute("next", next);
        request.setAttribute("username", username);

        if (username.isEmpty() || password == null || password.isEmpty()) {
            loginFailed(request, response, "请输入账号和密码");
            return;
        }
        Map<String, Object> account = Db.queryOne(
                "SELECT * FROM platform_user WHERE username = ? AND role = ?", username, role);
        if (account == null || !"ACTIVE".equals(account.get("status"))
                || !PasswordUtil.verify(password, String.valueOf(account.get("password_hash")))) {
            loginFailed(request, response, "账号或密码错误，或账号已停用");
            return;
        }
        boolean needsMember = !"ADMIN".equals(role);
        if (needsMember) {
            Object memberId = account.get("member_id");
            if (memberId == null) {
                loginFailed(request, response, "账号未绑定会员，无法登录");
                return;
            }
            Map<String, Object> member = Db.queryOne("SELECT * FROM member WHERE id = ?", memberId);
            if (member == null || !"ACTIVE".equals(member.get("status"))) {
                loginFailed(request, response, "所属会员已停用，无法登录");
                return;
            }
            String expectedType = "ADVERTISER".equals(role) ? "ECOMMERCE" : "MEDIA";
            if (!expectedType.equals(member.get("type"))) {
                loginFailed(request, response, "账号所属会员类型不正确");
                return;
            }
            if ("ADVERTISER".equals(role) && account.get("merchant_id") == null) {
                loginFailed(request, response, "投放商账号未绑定商家");
                return;
            }
        }

        HttpSession old = request.getSession(false);
        if (old != null) {
            old.invalidate();
        }
        HttpSession session = request.getSession(true);
        Map<String, Object> loginUser = new LinkedHashMap<>();
        loginUser.put("id", account.get("id"));
        loginUser.put("username", account.get("username"));
        loginUser.put("display_name", account.get("display_name"));
        loginUser.put("role", account.get("role"));
        loginUser.put("member_id", account.get("member_id"));
        loginUser.put("merchant_id", account.get("merchant_id"));
        loginUser.put("merchant_name", account.get("merchant_name"));
        loginUser.put("email", account.get("email"));
        session.setAttribute("loginUser", loginUser);
        session.setMaxInactiveInterval(60 * 60);
        Db.update("UPDATE platform_user SET last_login_at = NOW() WHERE id = ?", account.get("id"));

        String defaultHome = switch (role) {
            case "ADMIN" -> "/admin";
            case "ADVERTISER" -> "/advertiser";
            default -> "/provider";
        };
        String target = Web.safeNext(next, request.getContextPath(), defaultHome);
        response.sendRedirect(target);
    }

    private void loginFailed(HttpServletRequest request, HttpServletResponse response, String message)
            throws ServletException, IOException {
        request.setAttribute("loginError", message);
        request.getRequestDispatcher("/WEB-INF/jsp/login.jsp").forward(request, response);
    }

    public static String normalizeRole(String role) {
        if (role == null) {
            return "ADMIN";
        }
        String value = role.trim().toUpperCase();
        return ROLES.contains(value) ? value : "ADMIN";
    }
}

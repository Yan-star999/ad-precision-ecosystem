package com.adcloud.platform.web.admin;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.util.PasswordUtil;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/admin/accounts", "/admin/account"})
public class AdminAccountServlet extends HttpServlet {

    private static final List<String> ROLES = Arrays.asList("ADMIN", "ADVERTISER", "SLOT_PROVIDER");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String path = request.getRequestURI().substring(request.getContextPath().length());
        if (path.endsWith("/account")) {
            form(request, response);
        } else {
            List<Map<String, Object>> accounts = Db.query(
                    "SELECT u.id, u.username, u.display_name, u.role, u.member_id, u.merchant_id, u.merchant_name, " +
                            "u.email, u.status, u.last_login_at, u.created_at, m.name AS member_name, m.member_code, m.type AS member_type " +
                            "FROM platform_user u LEFT JOIN member m ON m.id=u.member_id ORDER BY u.role ASC, u.id ASC");
            request.setAttribute("accounts", accounts);
            request.setAttribute("activeNav", "accounts");
            request.getRequestDispatcher("/WEB-INF/jsp/admin/accounts.jsp").forward(request, response);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        long id = Web.longParam(request, "id", 0);
        String role = Web.param(request, "role").toUpperCase();
        String username = Web.param(request, "username");
        String displayName = Web.param(request, "displayName");
        String email = Web.param(request, "email");
        String password = request.getParameter("password");
        String status = Web.param(request, "status").toUpperCase();
        long memberId = Web.longParam(request, "memberId", 0);
        long merchantId = Web.longParam(request, "merchantId", 0);
        String merchantName = Web.param(request, "merchantName");

        Map<String, Object> existing = id > 0 ? Db.queryOne("SELECT * FROM platform_user WHERE id=?", id) : null;
        if (id > 0 && existing == null) {
            response.sendError(404);
            return;
        }
        @SuppressWarnings("unchecked")
        Map<String, Object> current = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        if (!"ACTIVE".equals(status) && !"DISABLED".equals(status)) {
            status = "ACTIVE";
        }
        if (existing != null) {
            role = String.valueOf(existing.get("role"));
            username = String.valueOf(existing.get("username"));
            memberId = existing.get("member_id") == null ? 0 : ((Number) existing.get("member_id")).longValue();
            merchantId = existing.get("merchant_id") == null ? 0 : ((Number) existing.get("merchant_id")).longValue();
        }
        String error = null;
        Map<String, Object> member = memberId > 0 ? Db.queryOne("SELECT * FROM member WHERE id=?", memberId) : null;
        if (displayName.isEmpty() || displayName.length() > 80) {
            error = "显示名称不能为空且不超过 80 字";
        } else if (username.isEmpty() || !username.matches("[A-Za-z0-9_.\\-]{3,50}")) {
            error = "登录名须为 3-50 位字母、数字、下划线、点或短横线";
        } else if (!ROLES.contains(role)) {
            error = "角色不正确";
        } else if (!email.isEmpty() && !email.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")) {
            error = "邮箱格式不正确";
        } else if (existing == null && (password == null || password.length() < 6)) {
            error = "新账号密码至少 6 位";
        } else if (password != null && !password.isEmpty() && password.length() < 6) {
            error = "密码至少 6 位";
        } else if (existing == null && "ADMIN".equals(role)) {
            memberId = 0;
            merchantId = 0;
            merchantName = "";
        } else if ("ADVERTISER".equals(role)) {
            if (member == null || !"ECOMMERCE".equals(member.get("type"))) {
                error = "广告投放商必须绑定电商类型的会员";
            } else if (merchantId <= 0 || merchantName.isEmpty() || merchantName.length() > 100) {
                error = "广告投放商必须填写商家 ID 与商家名称";
            }
        } else if ("SLOT_PROVIDER".equals(role)) {
            if (member == null || !"MEDIA".equals(member.get("type"))) {
                error = "广告位提供者必须绑定媒体类型的会员";
            }
            merchantId = 0;
            merchantName = "";
        } else if (existing == null && !ROLES.contains(role)) {
            error = "角色不正确";
        }
        if (error == null && existing == null
                && Db.queryOne("SELECT id FROM platform_user WHERE username=? AND role=?", username, role) != null) {
            error = "该角色下登录名已存在";
        }
        if (error == null && existing != null && current != null
                && ((Number) current.get("id")).longValue() == id && "DISABLED".equals(status)) {
            error = "不能停用当前正在登录的管理员账号";
        }

        if (error != null) {
            Map<String, Object> form = new LinkedHashMap<>();
            if (existing != null) {
                form.putAll(existing);
            }
            form.put("id", id);
            form.put("role", role);
            form.put("username", username);
            form.put("display_name", displayName);
            form.put("email", email);
            form.put("status", status);
            form.put("member_id", memberId);
            form.put("merchant_id", merchantId);
            form.put("merchant_name", merchantName);
            request.setAttribute("account", form);
            request.setAttribute("isNew", existing == null);
            request.setAttribute("formError", error);
            request.setAttribute("members", Db.query("SELECT id, name, member_code, type, status FROM member ORDER BY type, id"));
            request.setAttribute("roles", ROLES);
            request.setAttribute("activeNav", "accounts");
            request.getRequestDispatcher("/WEB-INF/jsp/admin/account-form.jsp").forward(request, response);
            return;
        }

        LocalDateTime now = LocalDateTime.now();
        if (existing == null) {
            String hash = PasswordUtil.hash(password);
            Db.insert("INSERT INTO platform_user (username, password_hash, display_name, role, member_id, merchant_id, " +
                            "merchant_name, email, status, created_at) VALUES (?,?,?,?,?,?,?,?,?,?)",
                    username, hash, displayName, role, "ADMIN".equals(role) ? null : memberId,
                    "ADVERTISER".equals(role) ? merchantId : null,
                    "ADVERTISER".equals(role) ? merchantName : null,
                    email, status, now);
            Web.flash(request, "success", "平台账号创建成功");
        } else {
            if (password != null && !password.isEmpty()) {
                Db.update("UPDATE platform_user SET display_name=?, email=?, status=?, merchant_name=?, password_hash=? WHERE id=?",
                        displayName, email, status, "ADVERTISER".equals(role) ? merchantName : null, PasswordUtil.hash(password), id);
            } else {
                Db.update("UPDATE platform_user SET display_name=?, email=?, status=?, merchant_name=? WHERE id=?",
                        displayName, email, status, "ADVERTISER".equals(role) ? merchantName : null, id);
            }
            Web.flash(request, "success", "平台账号已更新");
        }
        response.sendRedirect(request.getContextPath() + "/admin/accounts");
    }

    private void form(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        long id = Web.longParam(request, "id", 0);
        Map<String, Object> account = null;
        if (id > 0) {
            account = Db.queryOne("SELECT * FROM platform_user WHERE id=?", id);
            if (account == null) {
                response.sendError(404);
                return;
            }
        }
        String role = request.getParameter("role");
        if (role == null || !ROLES.contains(role.toUpperCase())) {
            role = account == null ? "ADVERTISER" : String.valueOf(account.get("role"));
        } else {
            role = role.toUpperCase();
        }
        request.setAttribute("account", account);
        request.setAttribute("presetRole", role);
        request.setAttribute("isNew", account == null);
        request.setAttribute("members", Db.query("SELECT id, name, member_code, type, status FROM member ORDER BY type, id"));
        request.setAttribute("roles", ROLES);
        request.setAttribute("activeNav", "accounts");
        request.getRequestDispatcher("/WEB-INF/jsp/admin/account-form.jsp").forward(request, response);
    }
}

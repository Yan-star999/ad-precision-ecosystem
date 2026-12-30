package com.adcloud.platform.web.admin;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/admin/members", "/admin/member"})
public class AdminMemberServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String path = request.getRequestURI().substring(request.getContextPath().length());
        if (path.endsWith("/member")) {
            form(request, response);
        } else {
            List<Map<String, Object>> members = Db.query(
                    "SELECT m.*, " +
                            "(SELECT COUNT(*) FROM platform_user u WHERE u.member_id=m.id) AS accounts, " +
                            "(SELECT COUNT(*) FROM ad_slot s WHERE s.member_id=m.id) AS slots, " +
                            "(SELECT COUNT(*) FROM ad_request r WHERE r.member_id=m.id) AS requests, " +
                            "(SELECT COALESCE(SUM(b.cost),0) FROM billing_record b WHERE b.member_id=m.id) AS gross " +
                            "FROM member m ORDER BY m.type ASC, m.id ASC");
            request.setAttribute("members", members);
            request.setAttribute("activeNav", "members");
            request.getRequestDispatcher("/WEB-INF/jsp/admin/members.jsp").forward(request, response);
        }
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        long id = Web.longParam(request, "id", 0);
        String name = Web.param(request, "name");
        String domain = Web.param(request, "domain");
        String contactName = Web.param(request, "contactName");
        String contactEmail = Web.param(request, "contactEmail");
        String status = Web.param(request, "status").toUpperCase();
        String revenueRaw = Web.param(request, "revenueShare");
        String type = Web.param(request, "type").toUpperCase();
        String code = Web.param(request, "memberCode").toUpperCase();

        Map<String, Object> existing = id > 0 ? Db.queryOne("SELECT * FROM member WHERE id=?", id) : null;
        if (id > 0 && existing == null) {
            response.sendError(404);
            return;
        }
        if (!"ACTIVE".equals(status) && !"DISABLED".equals(status)) {
            status = "ACTIVE";
        }
        if (existing != null) {
            type = String.valueOf(existing.get("type"));
            code = String.valueOf(existing.get("member_code"));
        }
        String error = null;
        BigDecimal revenueShare = null;
        if (name.isEmpty() || name.length() > 100) {
            error = "会员名称不能为空且不超过 100 字";
        } else if ("MEDIA".equals(type)) {
            try {
                revenueShare = new BigDecimal(revenueRaw).setScale(4, RoundingMode.HALF_UP);
                if (revenueShare.compareTo(BigDecimal.ZERO) < 0 || revenueShare.compareTo(BigDecimal.ONE) > 0) {
                    error = "媒体分成比例必须在 0 到 1 之间";
                }
            } catch (Exception e) {
                error = "媒体分成比例格式错误";
            }
        } else {
            revenueShare = BigDecimal.ONE.setScale(4, RoundingMode.HALF_UP);
        }
        if (error == null && existing == null) {
            if (!"ECOMMERCE".equals(type) && !"MEDIA".equals(type)) {
                error = "会员类型不正确";
            } else if (!code.matches("[A-Z][A-Z0-9_]{2,39}")) {
                error = "会员编码须以大写字母开头，仅包含大写字母、数字、下划线，长度 3-40";
            } else if (Db.queryOne("SELECT id FROM member WHERE member_code=?", code) != null) {
                error = "会员编码已存在";
            }
        }
        if (error == null && domain.length() > 255) {
            error = "站点地址过长";
        }
        if (error == null && (contactName.length() > 80 || contactEmail.length() > 120)) {
            error = "联系人信息过长";
        }
        if (error == null && !contactEmail.isEmpty() && !contactEmail.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")) {
            error = "联系邮箱格式不正确";
        }

        if (error != null) {
            Map<String, Object> form = new LinkedHashMap<>();
            if (existing != null) {
                form.putAll(existing);
            }
            form.put("id", id);
            form.put("name", name);
            form.put("type", type);
            form.put("member_code", code);
            form.put("domain", domain);
            form.put("contact_name", contactName);
            form.put("contact_email", contactEmail);
            form.put("status", status);
            form.put("revenue_share", revenueRaw);
            request.setAttribute("member", form);
            request.setAttribute("formError", error);
            request.setAttribute("activeNav", "members");
            request.getRequestDispatcher("/WEB-INF/jsp/admin/member-form.jsp").forward(request, response);
            return;
        }

        LocalDateTime now = LocalDateTime.now();
        if (existing == null) {
            String apiKey = "ak_" + randomHex(10);
            String apiSecret = "sk_" + randomHex(20);
            long newId = Db.insert(
                    "INSERT INTO member (member_code, name, type, domain, contact_name, contact_email, api_key, api_secret, " +
                            "revenue_share, status, created_at, updated_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
                    code, name, type, domain, contactName, contactEmail, apiKey, apiSecret, revenueShare, status, now, now);
            Web.flash(request, "success", "会员创建成功，请复制并妥善保存 API Key 与 API Secret");
            response.sendRedirect(request.getContextPath() + "/admin/member?id=" + newId);
        } else {
            Db.update("UPDATE member SET name=?, domain=?, contact_name=?, contact_email=?, revenue_share=?, status=?, " +
                            "updated_at=? WHERE id=?",
                    name, domain, contactName, contactEmail, revenueShare, status, now, id);
            Web.flash(request, "success", "会员信息已更新");
            response.sendRedirect(request.getContextPath() + "/admin/member?id=" + id);
        }
    }

    private void form(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        long id = Web.longParam(request, "id", 0);
        Map<String, Object> member = null;
        if (id > 0) {
            member = Db.queryOne("SELECT * FROM member WHERE id=?", id);
            if (member == null) {
                response.sendError(404);
                return;
            }
        }
        request.setAttribute("member", member);
        request.setAttribute("activeNav", "members");
        request.setAttribute("isNew", member == null);
        request.getRequestDispatcher("/WEB-INF/jsp/admin/member-form.jsp").forward(request, response);
    }

    private String randomHex(int byteCount) {
        byte[] bytes = new byte[byteCount];
        new SecureRandom().nextBytes(bytes);
        return HexFormat.of().formatHex(bytes);
    }
}

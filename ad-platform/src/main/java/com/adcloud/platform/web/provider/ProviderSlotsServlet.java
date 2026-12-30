package com.adcloud.platform.web.provider;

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
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/provider/slots", "/provider/slot"})
public class ProviderSlotsServlet extends HttpServlet {

    private static final List<String> FORMATS = Arrays.asList("BANNER", "FEED", "VIDEO");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        String path = request.getRequestURI().substring(request.getContextPath().length());
        if (path.endsWith("/slot")) {
            long id = Web.longParam(request, "id", 0);
            Map<String, Object> slot = null;
            if (id > 0) {
                slot = Db.queryOne("SELECT * FROM ad_slot WHERE id=? AND member_id=?", id, memberId);
                if (slot == null) {
                    response.sendError(404);
                    return;
                }
            }
            request.setAttribute("slot", slot);
            request.setAttribute("formats", FORMATS);
            request.setAttribute("activeNav", "slots");
            request.getRequestDispatcher("/WEB-INF/jsp/provider/slot-form.jsp").forward(request, response);
            return;
        }
        List<Map<String, Object>> slots = Db.query(
                "SELECT s.*, " +
                        "(SELECT COUNT(*) FROM ad_request r WHERE r.slot_id=s.id) AS requests, " +
                        "(SELECT COUNT(*) FROM ad_impression i WHERE i.slot_id=s.id) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click k WHERE k.slot_id=s.id) AS clicks, " +
                        "(SELECT COALESCE(SUM(b.media_income),0) FROM billing_record b WHERE b.slot_id=s.id) AS income " +
                        "FROM ad_slot s WHERE s.member_id=? ORDER BY s.id ASC", memberId);
        request.setAttribute("slots", slots);
        request.setAttribute("activeNav", "slots");
        request.getRequestDispatcher("/WEB-INF/jsp/provider/slots.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        long id = Web.longParam(request, "id", 0);
        String slotCode = Web.param(request, "slotCode").toLowerCase();
        String name = Web.param(request, "name");
        String format = Web.param(request, "format").toUpperCase();
        int width = Web.intParam(request, "width", 0);
        int height = Web.intParam(request, "height", 0);
        BigDecimal floorPrice = Web.decimalParam(request, "floorPrice");
        String description = Web.param(request, "description");
        String status = Web.param(request, "status").toUpperCase();
        Map<String, Object> existing = id > 0 ? Db.queryOne("SELECT * FROM ad_slot WHERE id=? AND member_id=?", id, memberId) : null;
        if (id > 0 && existing == null) {
            response.sendError(404);
            return;
        }
        if (!"ENABLED".equals(status) && !"DISABLED".equals(status)) {
            status = "ENABLED";
        }
        if (existing != null) {
            slotCode = String.valueOf(existing.get("slot_code"));
        }
        String error = null;
        if (existing == null && !slotCode.matches("[a-z][a-z0-9_]{2,39}")) {
            error = "广告位编码须以小写字母开头，仅包含小写字母、数字、下划线，长度 3-40";
        } else if (name.isEmpty() || name.length() > 100) {
            error = "广告位名称不能为空且不超过 100 字";
        } else if (!FORMATS.contains(format)) {
            error = "广告位类型不正确";
        } else if (width <= 0 || height <= 0 || width > 5000 || height > 5000) {
            error = "宽高必须是 1-5000 的整数";
        } else if (floorPrice == null || floorPrice.compareTo(BigDecimal.ZERO) < 0) {
            error = "底价不能为负数";
        } else if (description.length() > 255) {
            error = "广告位说明不能超过 255 字";
        } else if (existing == null && Db.queryOne(
                "SELECT id FROM ad_slot WHERE member_id=? AND slot_code=?", memberId, slotCode) != null) {
            error = "该广告位编码已存在";
        }
        if (error != null) {
            Map<String, Object> form = new LinkedHashMap<>();
            if (existing != null) {
                form.putAll(existing);
            }
            form.put("id", id);
            form.put("slot_code", slotCode);
            form.put("name", name);
            form.put("format", format);
            form.put("width", width);
            form.put("height", height);
            form.put("floor_price", floorPrice);
            form.put("description", description);
            form.put("status", status);
            request.setAttribute("slot", form);
            request.setAttribute("formError", error);
            request.setAttribute("formats", FORMATS);
            request.setAttribute("activeNav", "slots");
            request.getRequestDispatcher("/WEB-INF/jsp/provider/slot-form.jsp").forward(request, response);
            return;
        }
        LocalDateTime now = LocalDateTime.now();
        if (existing == null) {
            Db.insert("INSERT INTO ad_slot (member_id, slot_code, name, format, width, height, floor_price, description, " +
                            "status, created_at, updated_at) VALUES (?,?,?,?,?,?,?,?,?,?,?)",
                    memberId, slotCode, name, format, width, height, floorPrice.setScale(2, RoundingMode.HALF_UP),
                    description, status, now, now);
            Web.flash(request, "success", "广告位创建成功，请让媒体站点在广告请求中使用该 slotCode");
        } else {
            Db.update("UPDATE ad_slot SET name=?, format=?, width=?, height=?, floor_price=?, description=?, status=?, " +
                            "updated_at=? WHERE id=? AND member_id=?",
                    name, format, width, height, floorPrice.setScale(2, RoundingMode.HALF_UP), description, status, now, id, memberId);
            Web.flash(request, "success", "广告位已更新");
        }
        response.sendRedirect(request.getContextPath() + "/provider/slots");
    }
}

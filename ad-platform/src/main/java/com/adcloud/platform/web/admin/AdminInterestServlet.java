package com.adcloud.platform.web.admin;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.service.InterestService;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/admin/interests", "/admin/interest"})
public class AdminInterestServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String path = request.getRequestURI().substring(request.getContextPath().length());
        if (path.endsWith("/interest")) {
            String userKey = Web.param(request, "userKey");
            if (userKey.isEmpty() || !UserKeys.valid(userKey)) {
                response.sendError(400, "用户标识不合法");
                return;
            }
            Map<String, Object> summary = InterestService.profileSummary(userKey);
            Map<String, Object> behaviorSummary = Db.queryOne(
                    "SELECT COUNT(*) AS total, MAX(occurred_at) AS last_occurred_at FROM user_behavior WHERE user_key=?", userKey);
            List<Map<String, Object>> interests = Db.query(
                    "SELECT * FROM user_interest WHERE user_key=? ORDER BY weight DESC, category ASC", userKey);
            List<Map<String, Object>> behaviors = Db.query(
                    "SELECT * FROM user_behavior WHERE user_key=? ORDER BY occurred_at DESC, id DESC LIMIT 100", userKey);
            request.setAttribute("userKey", userKey);
            request.setAttribute("summary", summary);
            request.setAttribute("behaviorSummary", behaviorSummary);
            request.setAttribute("interests", interests);
            request.setAttribute("behaviors", behaviors);
            request.setAttribute("activeNav", "interests");
            request.getRequestDispatcher("/WEB-INF/jsp/admin/interest.jsp").forward(request, response);
            return;
        }
        String q = Web.param(request, "q");
        List<Map<String, Object>> profiles;
        if (q.isEmpty()) {
            profiles = Db.query(
                    "SELECT user_key, COUNT(*) AS category_count, SUM(weight) AS total_weight, MAX(updated_at) AS updated_at, " +
                            "GROUP_CONCAT(CONCAT(category, ' · ', ROUND(weight, 1)) ORDER BY weight DESC SEPARATOR '   ') AS summary " +
                            "FROM user_interest WHERE weight > 0 GROUP BY user_key ORDER BY updated_at DESC LIMIT 200");
        } else {
            profiles = Db.query(
                    "SELECT user_key, COUNT(*) AS category_count, SUM(weight) AS total_weight, MAX(updated_at) AS updated_at, " +
                            "GROUP_CONCAT(CONCAT(category, ' · ', ROUND(weight, 1)) ORDER BY weight DESC SEPARATOR '   ') AS summary " +
                            "FROM user_interest WHERE weight > 0 AND user_key LIKE ? GROUP BY user_key ORDER BY updated_at DESC LIMIT 200",
                    "%" + q + "%");
        }
        request.setAttribute("profiles", profiles);
        request.setAttribute("q", q);
        request.setAttribute("activeNav", "interests");
        request.getRequestDispatcher("/WEB-INF/jsp/admin/interests.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String userKey = Web.param(request, "userKey");
        String category = Web.param(request, "category");
        String action = Web.param(request, "action");
        if (!UserKeys.valid(userKey)) {
            response.sendError(400, "用户标识不合法");
            return;
        }
        String back = request.getContextPath() + "/admin/interest?userKey=" + URLEncoder.encode(userKey, StandardCharsets.UTF_8);
        try {
            switch (action) {
                case "save" -> {
                    if (category.isEmpty() || category.length() > 50) {
                        Web.flash(request, "error", "兴趣分类不能为空且不超过 50 字");
                    } else {
                        BigDecimal weight = Web.decimalParam(request, "weight");
                        if (weight == null || weight.compareTo(BigDecimal.ZERO) <= 0 || weight.compareTo(new BigDecimal("1000000")) > 0) {
                            Web.flash(request, "error", "兴趣权重必须是 0 到 1000000 之间的正数");
                        } else {
                            InterestService.setWeight(userKey, category, weight.setScale(2, RoundingMode.HALF_UP));
                            Web.flash(request, "success", "已保存兴趣「" + category + "」的权重");
                        }
                    }
                }
                case "delete" -> {
                    if (category.isEmpty()) {
                        Web.flash(request, "error", "缺少兴趣分类");
                    } else {
                        InterestService.delete(userKey, category);
                        Web.flash(request, "success", "已删除兴趣「" + category + "」");
                    }
                }
                case "rebuild" -> {
                    int count = InterestService.rebuild(userKey);
                    Web.flash(request, "success", "已根据历史行为重建兴趣档案，共 " + count + " 个分类");
                }
                default -> Web.flash(request, "error", "未知操作");
            }
        } catch (Exception e) {
            getServletContext().log("维护兴趣档案失败", e);
            Web.flash(request, "error", "操作失败，请稍后重试");
        }
        response.sendRedirect(back);
    }

    public static final class UserKeys {
        private UserKeys() {
        }

        public static boolean valid(String userKey) {
            return userKey != null && userKey.matches("[A-Za-z0-9_.@\\-]{1,64}");
        }
    }
}

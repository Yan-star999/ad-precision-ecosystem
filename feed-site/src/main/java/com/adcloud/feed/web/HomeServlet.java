package com.adcloud.feed.web;

import com.adcloud.common.config.AppConfig;
import com.adcloud.common.db.Db;
import com.adcloud.common.media.AdResult;
import com.adcloud.common.media.MediaAdService;
import com.adcloud.common.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"", "/home"})
public class HomeServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String uid = (String) request.getAttribute("currentUid");
        String tab = Web.param(request, "tab");
        String orderBy;
        if ("hot".equals(tab)) {
            orderBy = "likes DESC, comments DESC, posted_at DESC";
        } else if ("latest".equals(tab)) {
            orderBy = "posted_at DESC, id DESC";
        } else {
            tab = "recommend";
            orderBy = "(likes + comments * 2 + reposts * 3) DESC, posted_at DESC";
        }
        List<Map<String, Object>> posts = Db.query("SELECT * FROM post ORDER BY " + orderBy);
        List<Map<String, Object>> trends = Db.query(
                "SELECT * FROM trending ORDER BY heat DESC, id ASC");
        AdResult inlineAd = MediaAdService.serve(AppConfig.get("ad.slot.inline"), uid, "闪光信息流", "feed-home", 1);
        request.setAttribute("posts", posts);
        request.setAttribute("trends", trends);
        request.setAttribute("inlineAd", inlineAd);
        request.setAttribute("tab", tab);
        request.setAttribute("pageTitle", "闪光 · 记录此刻");
        request.getRequestDispatcher("/WEB-INF/jsp/index.jsp").forward(request, response);
    }
}

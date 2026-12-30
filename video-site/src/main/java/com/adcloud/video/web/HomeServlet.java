package com.adcloud.video.web;

import com.adcloud.common.config.AppConfig;
import com.adcloud.common.db.Db;
import com.adcloud.common.media.AdResult;
import com.adcloud.common.media.MediaAdService;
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
        List<Map<String, Object>> videos = Db.query(
                "SELECT * FROM video ORDER BY plays DESC, id ASC");
        Map<String, Object> featured = videos.isEmpty() ? null : videos.get(0);
        List<Map<String, Object>> grid = videos.size() > 1 ? videos.subList(1, videos.size()) : List.of();
        List<Map<String, Object>> ranking = videos.size() > 5 ? videos.subList(0, 5) : videos;
        AdResult preroll = MediaAdService.serve(AppConfig.get("ad.slot.preroll"), uid, "映界首页前贴片", "video-home", 1);
        request.setAttribute("featured", featured);
        request.setAttribute("videos", grid);
        request.setAttribute("ranking", ranking);
        request.setAttribute("prerollAd", preroll);
        request.setAttribute("pageTitle", "映界 · 每一帧都有故事");
        request.getRequestDispatcher("/WEB-INF/jsp/index.jsp").forward(request, response);
    }
}

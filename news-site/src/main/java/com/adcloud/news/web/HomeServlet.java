package com.adcloud.news.web;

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
        String category = Web.param(request, "category");
        List<Map<String, Object>> articles;
        if (category.isEmpty()) {
            articles = Db.query(
                    "SELECT id, title, summary, category, author, cover_key, views, published_at, is_featured " +
                            "FROM article ORDER BY is_featured DESC, published_at DESC");
        } else {
            articles = Db.query(
                    "SELECT id, title, summary, category, author, cover_key, views, published_at, is_featured " +
                            "FROM article WHERE category = ? ORDER BY is_featured DESC, published_at DESC", category);
        }
        Map<String, Object> featured = null;
        for (Map<String, Object> article : articles) {
            if (featured == null && "1".equals(String.valueOf(article.get("is_featured")))) {
                featured = article;
            }
        }
        if (featured == null && !articles.isEmpty()) {
            featured = articles.get(0);
        }
        if (featured != null) {
            final Object fid = featured.get("id");
            articles.removeIf(a -> String.valueOf(a.get("id")).equals(String.valueOf(fid)));
        }
        List<Map<String, Object>> hot = Db.query(
                "SELECT id, title, category, views FROM article ORDER BY views DESC LIMIT 6");
        AdResult topAd = MediaAdService.serve(AppConfig.get("ad.slot.top"), uid, "新闻首页顶部", "news-home", 1);
        AdResult sideAd = MediaAdService.serve(AppConfig.get("ad.slot.side"), uid, "新闻首页侧边栏", "news-home", 1);
        request.setAttribute("featured", featured);
        request.setAttribute("articles", articles);
        request.setAttribute("hot", hot);
        request.setAttribute("topAd", topAd);
        request.setAttribute("sideAd", sideAd);
        request.setAttribute("currentCategory", category);
        request.setAttribute("pageTitle", category.isEmpty() ? "晨星新闻 · 看见更大的世界" : "晨星新闻 · " + category);
        request.getRequestDispatcher("/WEB-INF/jsp/index.jsp").forward(request, response);
    }
}

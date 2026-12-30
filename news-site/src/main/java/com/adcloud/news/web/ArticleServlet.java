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

@WebServlet("/article")
public class ArticleServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        long id = Web.longParam(request, "id", 0L);
        Map<String, Object> article = Db.queryOne("SELECT * FROM article WHERE id = ?", id);
        if (article == null) {
            response.sendError(404, "文章不存在");
            return;
        }
        Db.update("UPDATE article SET views = views + 1 WHERE id = ?", id);
        article = Db.queryOne("SELECT * FROM article WHERE id = ?", id);
        List<Map<String, Object>> related = Db.query(
                "SELECT id, title, summary, category, cover_key, views, published_at FROM article " +
                        "WHERE id <> ? AND category = ? ORDER BY published_at DESC LIMIT 3", id, article.get("category"));
        List<Map<String, Object>> hot = Db.query(
                "SELECT id, title, category, views FROM article ORDER BY views DESC LIMIT 6");
        String uid = (String) request.getAttribute("currentUid");
        AdResult topAd = MediaAdService.serve(AppConfig.get("ad.slot.top"), uid, "新闻文章顶部", "news-article", 1);
        AdResult sideAd = MediaAdService.serve(AppConfig.get("ad.slot.side"), uid, "新闻文章侧边栏", "news-article", 1);
        request.setAttribute("article", article);
        request.setAttribute("related", related);
        request.setAttribute("hot", hot);
        request.setAttribute("topAd", topAd);
        request.setAttribute("sideAd", sideAd);
        request.setAttribute("currentCategory", String.valueOf(article.get("category")));
        request.setAttribute("pageTitle", article.get("title"));
        request.getRequestDispatcher("/WEB-INF/jsp/article.jsp").forward(request, response);
    }
}

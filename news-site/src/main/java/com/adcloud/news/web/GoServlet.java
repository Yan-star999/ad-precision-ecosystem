package com.adcloud.news.web;

import com.adcloud.common.integration.PlatformClient;
import com.adcloud.common.media.MediaAdService;
import com.adcloud.common.util.Web;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

/**
 * 广告点击跳转：先回传点击给广告平台，再跳转到平台保存的落地页。
 * 落地页由广告平台广告素材决定，不接收外部 URL，避免开放重定向。
 */
@WebServlet("/go")
public class GoServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws IOException {
        String requestId = Web.param(request, "requestId");
        long campaignId = Web.longParam(request, "campaignId", 0L);
        String fallback = request.getContextPath() + "/";
        if (requestId.isEmpty() || requestId.length() > 64 || campaignId <= 0) {
            response.sendRedirect(fallback);
            return;
        }
        PlatformClient.ApiResponse api = MediaAdService.reportClick(requestId, campaignId);
        String landing = null;
        if (api.ok() && api.data != null && api.data.has("landingUrl") && !api.data.get("landingUrl").isJsonNull()) {
            landing = api.data.get("landingUrl").getAsString();
        }
        if (landing == null || !safeLanding(landing)) {
            response.sendRedirect(fallback);
            return;
        }
        response.sendRedirect(landing);
    }

    private boolean safeLanding(String url) {
        if (url.startsWith("/") && !url.startsWith("//")) {
            return true;
        }
        String lower = url.toLowerCase();
        return (lower.startsWith("http://") || lower.startsWith("https://")) && !url.contains("\r") && !url.contains("\n");
    }
}

package com.adcloud.video.web;

import com.adcloud.common.media.MediaAdService;
import com.adcloud.common.util.Web;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;

@WebServlet("/api/ad/impression")
public class ImpressionServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws IOException {
        String requestId = Web.param(request, "requestId");
        long campaignId = Web.longParam(request, "campaignId", 0L);
        if (!requestId.isEmpty() && requestId.length() <= 64 && campaignId > 0) {
            MediaAdService.reportImpression(requestId, campaignId);
        }
        response.setStatus(HttpServletResponse.SC_NO_CONTENT);
    }
}

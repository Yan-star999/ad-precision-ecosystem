package com.adcloud.platform.web.advertiser;

import com.adcloud.platform.api.ApiSupport;
import com.adcloud.platform.service.CampaignService;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.Map;

@WebServlet("/advertiser/campaign/new")
public class AdvertiserCampaignNewServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        request.setAttribute("activeNav", "campaigns");
        request.setAttribute("input", new LinkedHashMap<String, Object>());
        request.getRequestDispatcher("/WEB-INF/jsp/advertiser/campaign-new.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        String campaignName = Web.param(request, "campaignName");
        String productId = Web.param(request, "productId");
        String productName = Web.param(request, "productName");
        String category = Web.param(request, "category");
        String title = Web.param(request, "title");
        String subtitle = Web.param(request, "subtitle");
        String imageUrl = Web.param(request, "imageUrl");
        String landingUrl = Web.param(request, "landingUrl");
        String billingModel = Web.param(request, "billingModel");
        if (productId.isEmpty()) {
            productId = "pf-" + System.currentTimeMillis();
        }
        Map<String, Object> input = new LinkedHashMap<>();
        input.put("campaignName", campaignName);
        input.put("productId", productId);
        input.put("productName", productName);
        input.put("category", category);
        input.put("title", title);
        input.put("subtitle", subtitle);
        input.put("imageUrl", imageUrl);
        input.put("landingUrl", landingUrl);
        input.put("billingModel", billingModel);
        input.put("budgetTotal", Web.param(request, "budgetTotal"));
        input.put("bidAmount", Web.param(request, "bidAmount"));
        try {
            long id = CampaignService.createFromAdvertiser(user, campaignName, productId, productName, category,
                    title, subtitle, imageUrl, landingUrl, Web.decimalParam(request, "budgetTotal"), billingModel,
                    Web.decimalParam(request, "bidAmount"));
            Web.flash(request, "success", "广告已创建并提交平台审核");
            response.sendRedirect(request.getContextPath() + "/advertiser/campaign?id=" + id);
        } catch (ApiSupport.ApiException e) {
            request.setAttribute("formError", e.getMessage());
            request.setAttribute("input", input);
            request.setAttribute("activeNav", "campaigns");
            request.getRequestDispatcher("/WEB-INF/jsp/advertiser/campaign-new.jsp").forward(request, response);
        } catch (Exception e) {
            getServletContext().log("投放商新建广告失败", e);
            request.setAttribute("formError", "创建失败，请稍后重试");
            request.setAttribute("input", input);
            request.setAttribute("activeNav", "campaigns");
            request.getRequestDispatcher("/WEB-INF/jsp/advertiser/campaign-new.jsp").forward(request, response);
        }
    }
}

package com.adcloud.video.web;

import com.adcloud.common.media.AdResult;
import com.adcloud.common.util.Html;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.Map;

/**
 * 映界视频前贴片广告渲染。创意由广告平台按访客兴趣返回，点击后跳转电商落地页。
 */
public final class AdRenderer {

    private AdRenderer() {
    }

    public static String preroll(AdResult result, String ctx) {
        if (result == null) {
            return placeholder(null);
        }
        if (!result.hasAds()) {
            return placeholder(result);
        }
        Map<String, String> ad = result.ads.get(0);
        String click = ctx + "/go?requestId=" + URLEncoder.encode(result.requestId == null ? "" : result.requestId, StandardCharsets.UTF_8)
                + "&campaignId=" + URLEncoder.encode(ad.getOrDefault("campaignId", ""), StandardCharsets.UTF_8);
        StringBuilder sb = new StringBuilder();
        sb.append("<div class=\"preroll-ad\" data-ad-impression=\"1\" data-request-id=\"")
                .append(Html.attr(result.requestId)).append("\" data-campaign-id=\"").append(Html.attr(ad.get("campaignId")))
                .append("\" data-imp-url=\"").append(Html.attr(ctx + "/api/ad/impression")).append("\">");
        sb.append("<a class=\"preroll-link\" href=\"").append(Html.attr(click)).append("\" target=\"_blank\" rel=\"noopener sponsored\">");
        if (ad.get("imageUrl") != null && !ad.get("imageUrl").isEmpty()) {
            sb.append("<img class=\"preroll-img\" src=\"").append(Html.attr(ad.get("imageUrl"))).append("\" alt=\"前贴片广告素材\">");
        } else {
            sb.append("<div class=\"preroll-img preroll-gradient\"></div>");
        }
        sb.append("<div class=\"preroll-shade\"></div>");
        sb.append("<div class=\"preroll-top\"><span class=\"preroll-label\">AD · 前贴片</span><span class=\"preroll-skip\">跳过广告</span></div>");
        sb.append("<div class=\"preroll-copy\">");
        sb.append("<span class=\"preroll-reason\">兴趣匹配 · ").append(Html.esc(ad.get("category"))).append("</span>");
        sb.append("<h3>").append(Html.esc(ad.get("title"))).append("</h3>");
        sb.append("<p>").append(Html.esc(ad.get("subtitle"))).append("</p>");
        sb.append("<span class=\"preroll-cta\">查看商品 <i>→</i></span>");
        sb.append("</div>");
        sb.append("<div class=\"preroll-foot\"><span>").append(Html.esc(ad.get("merchantName"))).append("</span><span>广告 · 兴趣推荐</span></div>");
        sb.append("</a></div>");
        return sb.toString();
    }

    private static String placeholder(AdResult result) {
        String title;
        String desc;
        if (result != null && !result.hasUid) {
            title = "关联电商身份，解锁专属前贴片";
            desc = "在顶部输入星选商城访客标识，或从商城商品页点击「去媒体看专属广告」，平台将根据你的浏览兴趣返回广告。";
        } else if (result != null && result.error != null) {
            title = "广告服务暂时不可用";
            desc = "映界已经向广告平台请求前贴片广告，但暂时没有收到响应，请稍后刷新。";
        } else if (result != null) {
            title = "暂时没有匹配你的前贴片广告";
            desc = "当前兴趣：" + (result.topSummary().isEmpty() ? "暂无兴趣记录" : result.topSummary()) + "。去星选商城再逛几件商品，稍后再来看。";
        } else {
            title = "前贴片广告位";
            desc = "关联电商身份后，这里会出现与你兴趣匹配的前贴片广告。";
        }
        return "<div class=\"preroll-ad preroll-empty\">"
                + "<div class=\"preroll-top\"><span class=\"preroll-label\">AD · 前贴片</span></div>"
                + "<div class=\"preroll-empty-orb\"><span>映</span></div>"
                + "<div class=\"preroll-empty-copy\"><b>" + Html.esc(title) + "</b><p>" + Html.esc(desc) + "</p></div>"
                + "<div class=\"preroll-empty-bar\"><i></i></div>"
                + "</div>";
    }
}

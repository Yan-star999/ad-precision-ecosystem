<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> c = (Map<String, Object>) request.getAttribute("campaign");
    Map<String, Object> perf = (Map<String, Object>) request.getAttribute("perf");
    List<Map<String, Object>> audits = (List<Map<String, Object>>) request.getAttribute("audits");
    List<Map<String, Object>> recentRequests = (List<Map<String, Object>>) request.getAttribute("recentRequests");
    String ctx = request.getContextPath();
    String status = String.valueOf(c.get("status"));
    String statusLabel = switch (status) {
        case "PENDING" -> "待审核";
        case "APPROVED" -> "待投放";
        case "ACTIVE" -> "投放中";
        case "PAUSED" -> "已暂停";
        case "REJECTED" -> "已驳回";
        case "COMPLETED" -> "已完成";
        default -> status;
    };
    String badgeClass = switch (status) {
        case "PENDING" -> "b-pending";
        case "APPROVED" -> "b-approved";
        case "ACTIVE" -> "b-active";
        case "PAUSED" -> "b-paused";
        case "REJECTED" -> "b-rejected";
        case "COMPLETED" -> "b-completed";
        default -> "b-disabled";
    };
    java.math.BigDecimal total = (java.math.BigDecimal) c.get("budget_total");
    java.math.BigDecimal spent = (java.math.BigDecimal) c.get("budget_spent");
    int pct = 0;
    if (total != null && spent != null && total.compareTo(java.math.BigDecimal.ZERO) > 0) {
        pct = spent.multiply(new java.math.BigDecimal("100")).divide(total, 0, java.math.RoundingMode.HALF_UP).intValue();
        pct = Math.min(100, Math.max(0, pct));
    }
    request.setAttribute("pageTitle", "审核广告");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow"><a href="<%= ctx %>/admin/campaigns">广告审核</a> / #<%= c.get("id") %></div>
                <h1 class="page-title"><%= Html.esc(c.get("name")) %></h1>
                <p class="page-sub"><%= Html.esc(c.get("merchant_name")) %> 提交 · <%= "ECOMMERCE".equals(c.get("source")) ? "来自电商网站" : "来自平台投放商工作台" %></p>
            </div>
            <div class="head-actions">
                <span class="badge <%= badgeClass %>"><%= statusLabel %></span>
                <a class="btn btn-ghost" href="<%= ctx %>/admin/campaigns">返回列表</a>
            </div>
        </div>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">素材预览</h2>
                        <p class="card-sub">媒体站点将使用这份创意渲染广告位</p>
                    </div>
                    <span class="tag tag-blue"><%= Html.esc(c.get("category")) %></span>
                </div>
                <div class="card-body">
                    <div class="creative">
                        <div class="creative-img">
                            <% if (c.get("image_url") != null && !String.valueOf(c.get("image_url")).isEmpty()) { %>
                            <img src="<%= Html.attr(c.get("image_url")) %>" alt="广告素材">
                            <% } else { %>
                            <div class="empty"><b>未上传图片素材</b>仅使用标题与副标题展示</div>
                            <% } %>
                        </div>
                        <div class="creative-info">
                            <span class="ad-kicker">AD · 广告</span>
                            <h3 class="ad-title"><%= Html.esc(c.get("title")) %></h3>
                            <p class="ad-sub"><%= Html.esc(c.get("subtitle")) %></p>
                            <div class="ad-landing"><%= Html.esc(c.get("landing_url")) %></div>
                            <span class="ad-cta">了解详情 →</span>
                        </div>
                    </div>
                    <div class="divider"></div>
                    <div class="meta-row">
                        <span>商品：<b><%= Html.esc(c.get("product_name")) %></b></span>
                        <span>计费：<b><%= Html.esc(c.get("billing_model")) %></b></span>
                        <span>出价：<b>¥<%= Fmt.money(c.get("bid_amount")) %></b></span>
                    </div>
                </div>
                <% if ("PENDING".equals(status)) { %>
                <div class="card-foot" style="display:block">
                    <div class="alert-box blue" style="margin-bottom:14px">
                        审核通过后广告进入「待投放」状态，需要广告投放商在投放商工作台点击「启动投放」后才会在媒体广告位展示。
                    </div>
                    <form method="post" action="<%= ctx %>/admin/campaign/review">
                        <input type="hidden" name="campaignId" value="<%= c.get("id") %>">
                        <div class="field">
                            <label for="remark">审核意见（驳回时必填）</label>
                            <textarea class="textarea" id="remark" name="remark" maxlength="200"
                                      placeholder="例如：素材主图不清晰，请更换后重新提交；或通过时填写备注。"></textarea>
                            <span class="hint">审核意见会展示在广告审核历史和投放商广告详情中。</span>
                        </div>
                        <div class="form-actions">
                            <button class="btn btn-primary" type="submit" name="action" value="APPROVE">通过审核</button>
                            <button class="btn btn-danger" type="submit" name="action" value="REJECT"
                                    onclick="return confirm('确认驳回这条广告？投放商需要修改素材后重新提交。');">驳回广告</button>
                        </div>
                    </form>
                </div>
                <% } else if ("REJECTED".equals(status) && c.get("audit_remark") != null) { %>
                <div class="card-foot" style="display:block">
                    <div class="flash flash-error" style="margin:0">
                        <div><strong>驳回原因：</strong><%= Html.esc(c.get("audit_remark")) %></div>
                    </div>
                </div>
                <% } %>
            </section>

            <div class="stack">
                <section class="card">
                    <div class="card-head">
                        <h2 class="card-title">投放设置</h2>
                        <span class="tag"><%= "ECOMMERCE".equals(c.get("source")) ? "电商网站提交" : "投放商在平台创建" %></span>
                    </div>
                    <div class="card-body">
                        <div class="performance-row" style="margin-bottom:16px">
                            <div class="performance-chip"><span>曝光</span><b><%= Fmt.integer(perf.get("impressions")) %></b></div>
                            <div class="performance-chip"><span>点击</span><b><%= Fmt.integer(perf.get("clicks")) %></b></div>
                            <div class="performance-chip"><span>CTR</span><b><%= Fmt.ctr(perf.get("clicks"), perf.get("impressions")) %></b></div>
                            <div class="performance-chip"><span>已消耗</span><b>¥<%= Fmt.money(perf.get("spend")) %></b></div>
                        </div>
                        <div class="budget-cell" style="margin-bottom:16px">
                            <div class="budget-meta"><span>预算使用</span><b>¥<%= Fmt.money(spent) %> / ¥<%= Fmt.money(total) %></b></div>
                            <div class="progress"><i style="width:<%= pct %>%"></i></div>
                        </div>
                        <div class="kv-grid">
                            <div class="kv-item"><span>投放商家</span><b><%= Html.esc(c.get("merchant_name")) %></b></div>
                            <div class="kv-item"><span>投放商账号</span><b><%= Html.esc(c.get("advertiser_name")) %>（<%= Html.esc(c.get("advertiser_username")) %>）</b></div>
                            <div class="kv-item"><span>归属电商会员</span><b><%= Html.esc(c.get("member_name")) %></b></div>
                            <div class="kv-item"><span>提交时间</span><b><%= Fmt.dateTime(c.get("submitted_at")) %></b></div>
                            <div class="kv-item"><span>审核人</span><b><%= c.get("reviewer_name") == null ? "—" : Html.esc(c.get("reviewer_name")) %></b></div>
                            <div class="kv-item"><span>审核时间</span><b><%= c.get("reviewed_at") == null ? "—" : Fmt.dateTime(c.get("reviewed_at")) %></b></div>
                        </div>
                    </div>
                </section>

                <section class="card">
                    <div class="card-head">
                        <h2 class="card-title">审核与操作历史</h2>
                    </div>
                    <div class="card-body">
                        <% if (audits.isEmpty()) { %>
                        <div class="empty"><b>暂无历史记录</b>首次审核后会在这里留下记录。</div>
                        <% } else { %>
                        <div class="list">
                            <% for (Map<String, Object> a : audits) {
                                String action = String.valueOf(a.get("action"));
                                String actionLabel = "APPROVED".equals(action) ? "审核通过" : ("REJECTED".equals(action) ? "审核驳回" : ("RESUBMITTED".equals(action) ? "修改重提" : action));
                                String bcl = "APPROVED".equals(action) ? "b-active" : ("REJECTED".equals(action) ? "b-rejected" : "b-pending");
                            %>
                            <div class="list-item">
                                <div class="list-body">
                                    <span class="list-title"><%= actionLabel %> · <%= Html.esc(a.get("admin_name") == null ? "投放商" : a.get("admin_name")) %></span>
                                    <span class="list-sub"><%= a.get("remark") == null || String.valueOf(a.get("remark")).isEmpty() ? "无附加说明" : Html.esc(a.get("remark")) %> · <%= Fmt.dateTime(a.get("created_at")) %></span>
                                </div>
                                <span class="badge <%= bcl %>"><%= actionLabel %></span>
                            </div>
                            <% } %>
                        </div>
                        <% } %>
                    </div>
                </section>
            </div>
        </div>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">广告请求曝光记录</h2>
                    <p class="card-sub">平台向媒体返回过该广告的最近请求</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>请求 ID</th><th>访客标识</th><th>媒体</th><th>广告位</th><th>请求时间</th></tr></thead>
                    <tbody>
                    <% if (recentRequests.isEmpty()) { %>
                    <tr><td colspan="5"><div class="empty"><b>暂无广告请求命中</b>当用户兴趣与广告分类匹配且广告在投时，这里会出现请求记录。</div></td></tr>
                    <% } else { for (Map<String, Object> r : recentRequests) { %>
                    <tr>
                        <td class="mono tiny"><%= Html.esc(r.get("request_id")) %></td>
                        <td><%= Html.esc(r.get("user_key")) %></td>
                        <td><%= Html.esc(r.get("media_name")) %></td>
                        <td><%= Html.esc(r.get("slot_name")) %></td>
                        <td class="num"><%= Fmt.shortDate(r.get("created_at")) %></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>

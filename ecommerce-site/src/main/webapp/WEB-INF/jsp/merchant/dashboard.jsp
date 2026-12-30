<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html" %>
<%
    Map<String, Object> merchant = (Map<String, Object>) session.getAttribute("merchant");
    Map<String, Object> summary = (Map<String, Object>) request.getAttribute("summary");
    Map<String, Object> adSummary = (Map<String, Object>) request.getAttribute("adSummary");
    List<Map<String, Object>> products = (List<Map<String, Object>>) request.getAttribute("products");
    List<Map<String, Object>> recentAds = (List<Map<String, Object>>) request.getAttribute("recentAds");
    String ctx = request.getContextPath();
    request.setAttribute("merchantNav", "products");
    request.setAttribute("pageTitle", "商家中心");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/merchant-head.jspf"/>
<main class="merchant-main">
    <div class="wrap">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="merchant-hero">
            <div>
                <span class="eyebrow">Merchant Center</span>
                <h1><%= Html.esc(merchant.get("shop_name")) %> · 商家中心</h1>
                <p>管理你的商品，挑选在售商品生成广告素材与预算，提交广告平台审核。浏览行为由商城用户端实时上报，无需商家手动操作。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-ghost" href="<%= ctx %>/merchant/ads">广告投放</a>
                <a class="btn btn-primary" href="<%= ctx %>/merchant/product">＋ 新增商品</a>
            </div>
        </div>

        <div class="merchant-stats">
            <div class="stat-card">
                <div class="label">在售商品</div>
                <div class="value"><%= Fmt.integer(summary.get("active_products")) %> <span style="font-size:13px;color:var(--muted);font-weight:500">/ <%= Fmt.integer(summary.get("product_count")) %></span></div>
                <div class="note">商品总数 / 在售数量</div>
            </div>
            <div class="stat-card">
                <div class="label">已提交广告</div>
                <div class="value"><%= Fmt.integer(adSummary.get("ad_count")) %></div>
                <div class="note">其中 <%= Fmt.integer(adSummary.get("active_ads")) %> 条正在投放</div>
            </div>
            <div class="stat-card">
                <div class="label">等待平台审核</div>
                <div class="value"><%= Fmt.integer(adSummary.get("pending_ads")) %></div>
                <div class="note">审核通过后到广告平台启动</div>
            </div>
            <div class="stat-card">
                <div class="label">被驳回广告</div>
                <div class="value"><%= Fmt.integer(adSummary.get("rejected_ads")) %></div>
                <div class="note">可在广告平台修改素材后重提</div>
            </div>
        </div>

        <section class="card">
            <div class="card-head">
                <div>
                    <h2 class="card-title">我的商品</h2>
                    <p class="card-sub">商品分类会作为广告精准投放的匹配依据；下架商品不会再出现在商城中</p>
                </div>
                <a class="btn btn-sm btn-primary" href="<%= ctx %>/merchant/product">＋ 新增商品</a>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>商品</th><th>分类</th><th>价格</th><th>库存 / 销量</th><th>状态</th><th></th></tr></thead>
                    <tbody>
                    <% if (products == null || products.isEmpty()) { %>
                    <tr><td colspan="6"><div class="empty"><b>还没有商品</b>创建第一件商品，随后就可以用它提交广告。</div></td></tr>
                    <% } else { for (Map<String, Object> p : products) { %>
                    <tr>
                        <td>
                            <div class="product-cell">
                                <span class="mini-thumb"><img src="<%= ctx %>/assets/img/products/<%= Html.attr(p.get("image_file")) %>" alt=""></span>
                                <div>
                                    <div class="cell-main"><%= Html.esc(p.get("name")) %></div>
                                    <span class="cell-sub">#<%= p.get("id") %> · <%= Html.esc(p.get("subtitle")) %></span>
                                </div>
                            </div>
                        </td>
                        <td><span class="tag tag-brand"><%= Html.esc(p.get("category_name")) %></span></td>
                        <td class="num"><b>¥<%= Fmt.money(p.get("price")) %></b></td>
                        <td>
                            <div class="num"><%= Fmt.integer(p.get("stock")) %> / <%= Fmt.integer(p.get("sales")) %></div>
                            <span class="cell-sub">库存 / 销量</span>
                        </td>
                        <td><span class="status <%= "ACTIVE".equals(p.get("status")) ? "s-active" : "s-paused" %>"><%= "ACTIVE".equals(p.get("status")) ? "在售" : "已下架" %></span></td>
                        <td class="nowrap">
                            <% if ("ACTIVE".equals(p.get("status"))) { %><a class="btn btn-sm btn-ghost" target="_blank" rel="noopener" href="<%= ctx %>/product?id=<%= p.get("id") %>">查看</a><% } %>
                            <a class="btn btn-sm btn-ghost" href="<%= ctx %>/merchant/product?id=<%= p.get("id") %>">编辑</a>
                        </td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>

        <div class="two-col section-gap" style="margin-top:18px">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">最近提交的广告</h2>
                        <p class="card-sub">状态来源于广告平台开放接口同步</p>
                    </div>
                    <a class="btn btn-sm btn-ghost" href="<%= ctx %>/merchant/ads">全部广告</a>
                </div>
                <div class="card-body">
                    <% if (recentAds == null || recentAds.isEmpty()) { %>
                    <div class="empty"><b>还没有提交广告</b>到「广告投放」选择一件在售商品创建素材与预算。</div>
                    <% } else { %>
                    <div class="ad-list">
                        <% for (Map<String, Object> a : recentAds) {
                            String status = String.valueOf(a.get("status"));
                            String label = switch (status) {
                                case "PENDING" -> "待审核";
                                case "APPROVED" -> "待投放";
                                case "ACTIVE" -> "投放中";
                                case "PAUSED" -> "已暂停";
                                case "REJECTED" -> "已驳回";
                                case "COMPLETED" -> "已完成";
                                default -> status;
                            };
                            String badge = switch (status) {
                                case "PENDING" -> "s-pending";
                                case "APPROVED" -> "s-approved";
                                case "ACTIVE" -> "s-active";
                                case "PAUSED" -> "s-paused";
                                case "REJECTED" -> "s-rejected";
                                case "COMPLETED" -> "s-completed";
                                default -> "s-paused";
                            };
                        %>
                        <div class="ad-item">
                            <div class="ad-item-body">
                                <span class="ad-item-title"><%= Html.esc(a.get("campaign_name")) %></span>
                                <span class="ad-item-sub"><%= Html.esc(a.get("creative_title")) %> · <%= label %></span>
                            </div>
                            <div class="ad-item-side">
                                <span class="status <%= badge %>"><%= label %></span>
                                <span class="tiny muted">平台 #<%= a.get("platform_campaign_id") %></span>
                            </div>
                        </div>
                        <% } %>
                    </div>
                    <% } %>
                </div>
            </section>

            <section class="card">
                <div class="card-head"><h2 class="card-title">投放流程说明</h2></div>
                <div class="card-body">
                    <div class="ad-list">
                        <div class="ad-item">
                            <span class="timeline-icon" style="width:32px;height:32px;border-radius:10px;display:grid;place-items:center;background:var(--brand-soft);color:#bf4521;font-weight:800">1</span>
                            <div class="ad-item-body">
                                <span class="ad-item-title">挑选商品创建广告</span>
                                <span class="ad-item-sub">在广告投放页填写创意、预算、CPM/CPC 出价，本地记录后调用平台接口提交审核。</span>
                            </div>
                        </div>
                        <div class="ad-item">
                            <span class="timeline-icon" style="width:32px;height:32px;border-radius:10px;display:grid;place-items:center;background:var(--brand-soft);color:#bf4521;font-weight:800">2</span>
                            <div class="ad-item-body">
                                <span class="ad-item-title">平台管理员审核</span>
                                <span class="ad-item-sub">审核通过后在广告投放商工作台显示为「待投放」，驳回会在列表里给出原因。</span>
                            </div>
                        </div>
                        <div class="ad-item">
                            <span class="timeline-icon" style="width:32px;height:32px;border-radius:10px;display:grid;place-items:center;background:var(--brand-soft);color:#bf4521;font-weight:800">3</span>
                            <div class="ad-item-body">
                                <span class="ad-item-title">投放商启动投放</span>
                                <span class="ad-item-sub">使用同名商家账号登录广告平台，启动广告后才进入媒体广告位。</span>
                            </div>
                        </div>
                    </div>
                </div>
                <div class="card-foot">
                    <span>商家账号与广告平台投放商账号通过商家 ID 关联，两个站点仍使用独立数据库。</span>
                </div>
            </section>
        </div>
    </div>
</main>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>

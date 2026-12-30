<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> user = (Map<String, Object>) session.getAttribute("loginUser");
    Map<String, Object> summary = (Map<String, Object>) request.getAttribute("summary");
    Map<String, Object> perf = (Map<String, Object>) request.getAttribute("perf");
    List<Map<String, Object>> daily = (List<Map<String, Object>>) request.getAttribute("dailySeries");
    List<Map<String, Object>> campaigns = (List<Map<String, Object>>) request.getAttribute("campaigns");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "投放概览");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/advertiser-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Advertiser Overview</div>
                <h1 class="page-title"><%= Html.esc(user.get("merchant_name")) %> 投放概览</h1>
                <p class="page-sub">这里汇总本商家在广告平台上的全部广告、预算消耗与流量表现。广告通过审核后，请点击「启动投放」让它进入媒体广告位。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-ghost" href="<%= ctx %>/advertiser/campaigns">全部广告</a>
                <a class="btn btn-primary" href="<%= ctx %>/advertiser/campaign/new">＋ 新建广告</a>
            </div>
        </div>

        <div class="hero-note" style="margin-bottom:18px">
            <span>当前投放账号：<b><%= Html.esc(user.get("display_name")) %></b> · 商家 ID <b>#<%= user.get("merchant_id") %></b></span>
            <span class="tag tag-teal">归属电商商家</span>
            <span class="tag">电商网站提交的广告会同步到本账号</span>
        </div>

        <div class="stats">
            <div class="stat">
                <div class="stat-label"><i>投</i> 正在投放</div>
                <div class="stat-value"><%= Fmt.integer(summary.get("active_count")) %></div>
                <div class="stat-note">共 <%= Fmt.integer(summary.get("total_campaigns")) %> 条广告 · 已暂停 <%= Fmt.integer(summary.get("paused_count")) %></div>
            </div>
            <div class="stat amber">
                <div class="stat-label"><i>审</i> 待审核 / 待投放</div>
                <div class="stat-value"><%= Fmt.integer(summary.get("pending_count")) %> <span style="font-size:14px;color:#94a3b8;font-weight:500">/ <%= Fmt.integer(summary.get("approved_count")) %></span></div>
                <div class="stat-note">驳回 <%= Fmt.integer(summary.get("rejected_count")) %> 条 · 已完成 <%= Fmt.integer(summary.get("completed_count")) %> 条</div>
            </div>
            <div class="stat teal">
                <div class="stat-label"><i>曝</i> 累计曝光</div>
                <div class="stat-value"><%= Fmt.integer(perf.get("impressions")) %></div>
                <div class="stat-note">点击 <%= Fmt.integer(perf.get("clicks")) %> 次 · CTR <b><%= Fmt.ctr(perf.get("clicks"), perf.get("impressions")) %></b></div>
            </div>
            <div class="stat purple">
                <div class="stat-label"><i>¥</i> 累计广告消耗</div>
                <div class="stat-value">¥<%= Fmt.money(perf.get("spend")) %></div>
                <div class="stat-note">管理预算 ¥<%= Fmt.money(summary.get("managed_budget")) %></div>
            </div>
        </div>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">近 7 日投放表现</h2>
                        <p class="card-sub">曝光、点击与广告消耗趋势，仅包含本商家广告</p>
                    </div>
                </div>
                <div class="card-body">
                    <div class="trend-chart" role="img" aria-label="近7日曝光、点击与消耗柱状图">
                        <% for (Map<String, Object> day : daily) { %>
                        <div class="trend-col">
                            <div class="trend-bars">
                                <div class="trend-bar imp" style="height:<%= day.get("impHeight") %>%" title="曝光 <%= day.get("impressions") %>"></div>
                                <div class="trend-bar click" style="height:<%= day.get("clickHeight") %>%" title="点击 <%= day.get("clicks") %>"></div>
                                <div class="trend-bar spend" style="height:<%= day.get("spendHeight") %>%" title="消耗 ¥<%= Fmt.money(day.get("spend")) %>"></div>
                            </div>
                            <div class="trend-labels"><%= Html.esc(day.get("label")) %></div>
                        </div>
                        <% } %>
                    </div>
                    <div class="chart-legend">
                        <span><i class="legend-imp"></i>曝光量</span>
                        <span><i class="legend-click"></i>点击量</span>
                        <span><i class="legend-spend"></i>广告消耗（各序列独立缩放）</span>
                    </div>
                </div>
            </section>

            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">状态分布</h2>
                        <p class="card-sub">从审核到投放的状态流转</p>
                    </div>
                </div>
                <div class="card-body">
                    <div class="list">
                        <div class="list-item">
                            <span class="badge b-pending">待审核</span>
                            <div class="list-body"><span class="list-title">等待平台管理员审核素材</span><span class="list-sub">审核通过后才会进入可投放状态</span></div>
                            <b class="num"><%= Fmt.integer(summary.get("pending_count")) %></b>
                        </div>
                        <div class="list-item">
                            <span class="badge b-approved">待投放</span>
                            <div class="list-body"><span class="list-title">审核已通过，等待你启动</span><span class="list-sub">到广告详情点击「启动投放」即可生效</span></div>
                            <b class="num"><%= Fmt.integer(summary.get("approved_count")) %></b>
                        </div>
                        <div class="list-item">
                            <span class="badge b-active">投放中</span>
                            <div class="list-body"><span class="list-title">正在媒体广告位参与精准匹配</span><span class="list-sub">按 CPM 或 CPC 实时扣减预算</span></div>
                            <b class="num"><%= Fmt.integer(summary.get("active_count")) %></b>
                        </div>
                        <div class="list-item">
                            <span class="badge b-rejected">已驳回</span>
                            <div class="list-body"><span class="list-title">需要修改素材后重新提交</span><span class="list-sub">驳回原因会展示在广告详情中</span></div>
                            <b class="num"><%= Fmt.integer(summary.get("rejected_count")) %></b>
                        </div>
                    </div>
                </div>
            </section>
        </div>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">最近调整的广告</h2>
                    <p class="card-sub">按更新时间倒序展示最近 6 条</p>
                </div>
                <a class="link tiny" href="<%= ctx %>/advertiser/campaigns">查看全部 →</a>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>广告素材</th><th>状态</th><th>预算使用</th><th>曝光</th><th>点击</th><th>CTR</th><th>消耗</th><th></th></tr></thead>
                    <tbody>
                    <% if (campaigns == null || campaigns.isEmpty()) { %>
                    <tr><td colspan="8"><div class="empty"><b>还没有广告</b>你可以等待电商网站提交广告，也可以点击右上角“新建广告”在平台直接创建。</div></td></tr>
                    <% } else { for (Map<String, Object> c : campaigns) {
                        String status = String.valueOf(c.get("status"));
                        String badgeClass = switch (status) {
                            case "PENDING" -> "b-pending";
                            case "APPROVED" -> "b-approved";
                            case "ACTIVE" -> "b-active";
                            case "PAUSED" -> "b-paused";
                            case "REJECTED" -> "b-rejected";
                            case "COMPLETED" -> "b-completed";
                            default -> "b-disabled";
                        };
                        String label = switch (status) {
                            case "PENDING" -> "待审核";
                            case "APPROVED" -> "待投放";
                            case "ACTIVE" -> "投放中";
                            case "PAUSED" -> "已暂停";
                            case "REJECTED" -> "已驳回";
                            case "COMPLETED" -> "已完成";
                            default -> status;
                        };
                        java.math.BigDecimal t = (java.math.BigDecimal) c.get("budget_total");
                        java.math.BigDecimal s = (java.math.BigDecimal) c.get("budget_spent");
                        int pct = t != null && s != null && t.compareTo(java.math.BigDecimal.ZERO) > 0
                                ? Math.min(100, s.multiply(new java.math.BigDecimal("100")).divide(t, 0, java.math.RoundingMode.HALF_UP).intValue()) : 0;
                    %>
                    <tr>
                        <td>
                            <div class="table-prod">
                                <div class="hero-thumb" style="width:58px;height:44px;flex-basis:58px">
                                    <% if (c.get("image_url") != null && !String.valueOf(c.get("image_url")).isEmpty()) { %><img src="<%= Html.attr(c.get("image_url")) %>" alt=""><% } %>
                                </div>
                                <div>
                                    <a class="cell-main" href="<%= ctx %>/advertiser/campaign?id=<%= c.get("id") %>"><%= Html.esc(c.get("title")) %></a>
                                    <span class="cell-sub"><%= Html.esc(c.get("product_name")) %> · <%= Html.esc(c.get("billing_model")) %> ¥<%= Fmt.money(c.get("bid_amount")) %></span>
                                </div>
                            </div>
                        </td>
                        <td><span class="badge <%= badgeClass %>"><%= label %></span></td>
                        <td class="budget-cell">
                            <div class="budget-meta"><span><%= pct %>%</span><b>¥<%= Fmt.money(s) %> / ¥<%= Fmt.money(t) %></b></div>
                            <div class="progress"><i style="width:<%= pct %>%"></i></div>
                        </td>
                        <td class="num"><%= Fmt.integer(c.get("impressions")) %></td>
                        <td class="num"><%= Fmt.integer(c.get("clicks")) %></td>
                        <td class="num"><%= Fmt.ctr(c.get("clicks"), c.get("impressions")) %></td>
                        <td class="num strong">¥<%= Fmt.money(c.get("spend")) %></td>
                        <td><a class="btn btn-sm btn-ghost" href="<%= ctx %>/advertiser/campaign?id=<%= c.get("id") %>">详情</a></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>

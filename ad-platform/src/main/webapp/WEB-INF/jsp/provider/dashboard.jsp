<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> member = (Map<String, Object>) request.getAttribute("member");
    Map<String, Object> summary = (Map<String, Object>) request.getAttribute("summary");
    List<Map<String, Object>> slots = (List<Map<String, Object>>) request.getAttribute("slots");
    List<Map<String, Object>> topCampaigns = (List<Map<String, Object>>) request.getAttribute("topCampaigns");
    List<Map<String, Object>> settlements = (List<Map<String, Object>>) request.getAttribute("settlements");
    List<Map<String, Object>> daily = (List<Map<String, Object>>) request.getAttribute("dailySeries");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "媒体概览");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/provider-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Media Partner Overview</div>
                <h1 class="page-title"><%= Html.esc(member.get("name")) %> · 广告位合作概览</h1>
                <p class="page-sub">媒体网站带访客标识请求广告，平台按访客兴趣匹配素材；媒体回传的曝光和点击形成计费流水，并按会员分成比例结算给媒体。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-ghost" href="<%= ctx %>/provider/reports">查看数据报表</a>
                <a class="btn btn-primary" href="<%= ctx %>/provider/slot">＋ 新增广告位</a>
            </div>
        </div>

        <div class="hero-note" style="margin-bottom:18px">
            <span>媒体会员：<b><%= Html.esc(member.get("name")) %></b></span>
            <span>会员编码 <span class="code"><%= Html.esc(member.get("member_code")) %></span></span>
            <span>收入分成 <b><%= Fmt.pct(member.get("revenue_share"), 1) %>%</b></span>
            <% if (member.get("domain") != null && !String.valueOf(member.get("domain")).isEmpty()) { %><span class="tag"><%= Html.esc(member.get("domain")) %></span><% } %>
        </div>

        <div class="stats">
            <div class="stat">
                <div class="stat-label"><i>位</i> 可用广告位</div>
                <div class="stat-value"><%= Fmt.integer(summary.get("enabled_slots")) %> <span style="font-size:15px;color:#94a3b8;font-weight:500">/ <%= Fmt.integer(summary.get("total_slots")) %></span></div>
                <div class="stat-note">今日广告请求 <%= Fmt.integer(summary.get("today_requests")) %> 次</div>
            </div>
            <div class="stat teal">
                <div class="stat-label"><i>曝</i> 累计曝光 / 点击</div>
                <div class="stat-value"><%= Fmt.integer(summary.get("impressions")) %> <span style="font-size:14px;color:#94a3b8;font-weight:500">/ <%= Fmt.integer(summary.get("clicks")) %></span></div>
                <div class="stat-note">CTR <b><%= Fmt.ctr(summary.get("clicks"), summary.get("impressions")) %></b> · 请求 <%= Fmt.integer(summary.get("ad_requests")) %> 次</div>
            </div>
            <div class="stat purple">
                <div class="stat-label"><i>¥</i> 累计媒体收入</div>
                <div class="stat-value">¥<%= Fmt.money(summary.get("income")) %></div>
                <div class="stat-note">对应广告流水 ¥<%= Fmt.money(summary.get("gross")) %> · 平台服务费 ¥<%= Fmt.money(summary.get("platform_fee")) %></div>
            </div>
            <div class="stat amber">
                <div class="stat-label"><i>结</i> 待结算收入</div>
                <div class="stat-value">¥<%= Fmt.money(summary.get("unsettled_income")) %></div>
                <div class="stat-note">由平台管理员在结算中心生成结算单</div>
            </div>
        </div>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">近 7 日媒体表现</h2>
                        <p class="card-sub">广告请求回传后的曝光、点击与媒体分成趋势</p>
                    </div>
                </div>
                <div class="card-body">
                    <div class="trend-chart" role="img" aria-label="近7日媒体曝光、点击与收入柱状图">
                        <% for (Map<String, Object> day : daily) { %>
                        <div class="trend-col">
                            <div class="trend-bars">
                                <div class="trend-bar imp" style="height:<%= day.get("impHeight") %>%" title="曝光 <%= day.get("impressions") %>"></div>
                                <div class="trend-bar click" style="height:<%= day.get("clickHeight") %>%" title="点击 <%= day.get("clicks") %>"></div>
                                <div class="trend-bar spend" style="height:<%= day.get("incomeHeight") %>%" title="媒体收入 ¥<%= Fmt.money(day.get("income")) %>"></div>
                            </div>
                            <div class="trend-labels"><%= Html.esc(day.get("label")) %></div>
                        </div>
                        <% } %>
                    </div>
                    <div class="chart-legend">
                        <span><i class="legend-imp"></i>曝光量</span>
                        <span><i class="legend-click"></i>点击量</span>
                        <span><i class="legend-spend"></i>媒体收入（各序列独立缩放）</span>
                    </div>
                </div>
            </section>

            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">最近结算单</h2>
                        <p class="card-sub">由平台管理员生成，只读</p>
                    </div>
                    <a class="link tiny" href="<%= ctx %>/provider/settlements">全部账单 →</a>
                </div>
                <div class="card-body">
                    <% if (settlements == null || settlements.isEmpty()) { %>
                    <div class="empty"><b>还没有结算单</b>平台管理员完成结算后，这里会显示结算单号与到账金额。</div>
                    <% } else { %>
                    <div class="list">
                        <% for (Map<String, Object> s : settlements) { %>
                        <div class="list-item">
                            <span class="icon-box">¥</span>
                            <div class="list-body">
                                <span class="list-title mono"><%= Html.esc(s.get("settlement_no")) %></span>
                                <span class="list-sub"><%= Fmt.date(s.get("period_start")) %> ~ <%= Fmt.date(s.get("period_end")) %> · 曝光 <%= Fmt.integer(s.get("impression_count")) %> · 点击 <%= Fmt.integer(s.get("click_count")) %></span>
                            </div>
                            <b class="num text-green">¥<%= Fmt.money(s.get("media_income")) %></b>
                        </div>
                        <% } %>
                    </div>
                    <% } %>
                </div>
            </section>
        </div>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">广告位列表</h2>
                    <p class="card-sub">媒体站点通过 slotCode 请求广告，状态为「停用」的广告位不再返回广告</p>
                </div>
                <a class="btn btn-sm btn-ghost" href="<%= ctx %>/provider/slots">管理广告位</a>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>广告位</th><th>类型</th><th>尺寸</th><th>请求</th><th>曝光</th><th>点击</th><th>媒体收入</th><th>状态</th><th></th></tr></thead>
                    <tbody>
                    <% if (slots == null || slots.isEmpty()) { %>
                    <tr><td colspan="9"><div class="empty"><b>还没有广告位</b>点击“新增广告位”创建第一个广告位。</div></td></tr>
                    <% } else { for (Map<String, Object> s : slots) { %>
                    <tr>
                        <td>
                            <div class="cell-main"><%= Html.esc(s.get("name")) %></div>
                            <span class="cell-sub mono"><%= Html.esc(s.get("slot_code")) %></span>
                        </td>
                        <td><span class="tag tag-purple"><%= Html.esc(s.get("format")) %></span></td>
                        <td class="num"><%= s.get("width") %> × <%= s.get("height") %></td>
                        <td class="num"><%= Fmt.integer(s.get("requests")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("impressions")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("clicks")) %></td>
                        <td class="num strong">¥<%= Fmt.money(s.get("income")) %></td>
                        <td><span class="badge <%= "ENABLED".equals(s.get("status")) ? "b-active" : "b-disabled" %>"><%= "ENABLED".equals(s.get("status")) ? "启用" : "停用" %></span></td>
                        <td><a class="btn btn-sm btn-ghost" href="<%= ctx %>/provider/slot?id=<%= s.get("id") %>">编辑</a></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">为本媒体带来收入的广告</h2>
                    <p class="card-sub">按媒体收入从高到低，最多展示 5 条</p>
                </div>
                <a class="link tiny" href="<%= ctx %>/provider/reports">完整报表 →</a>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>广告</th><th>商家</th><th>分类</th><th>计费事件</th><th>广告流水</th><th>媒体收入</th></tr></thead>
                    <tbody>
                    <% if (topCampaigns == null || topCampaigns.isEmpty()) { %>
                    <tr><td colspan="6"><div class="empty"><b>还没有广告投放记录</b>当媒体广告位请求并曝光后，这里会出现带来收入的广告。</div></td></tr>
                    <% } else { for (Map<String, Object> c : topCampaigns) { %>
                    <tr>
                        <td><div class="cell-main"><%= Html.esc(c.get("name")) %></div><span class="cell-sub">#<%= c.get("id") %></span></td>
                        <td><%= Html.esc(c.get("merchant_name")) %></td>
                        <td><span class="tag tag-blue"><%= Html.esc(c.get("category")) %></span></td>
                        <td class="num"><%= Fmt.integer(c.get("events")) %></td>
                        <td class="num">¥<%= Fmt.money(c.get("gross")) %></td>
                        <td class="num strong">¥<%= Fmt.money(c.get("income")) %></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>

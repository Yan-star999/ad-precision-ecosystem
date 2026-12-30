<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> summary = (Map<String, Object>) request.getAttribute("summary");
    List<Map<String, Object>> pending = (List<Map<String, Object>>) request.getAttribute("pendingCampaigns");
    List<Map<String, Object>> mediaStats = (List<Map<String, Object>>) request.getAttribute("mediaStats");
    List<Map<String, Object>> daily = (List<Map<String, Object>>) request.getAttribute("dailySeries");
    List<Map<String, Object>> audits = (List<Map<String, Object>>) request.getAttribute("recentAudits");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "数据总览");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Platform Overview</div>
                <h1 class="page-title">生态运行总览</h1>
                <p class="page-sub">从电商行为到媒体曝光，实时查看广告平台上的会员、广告、流量与结算状态。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-ghost" href="<%= ctx %>/admin/interests">维护兴趣档案</a>
                <a class="btn btn-primary" href="<%= ctx %>/admin/campaigns?status=PENDING">审核待审广告</a>
            </div>
        </div>

        <div class="stats">
            <div class="stat amber">
                <div class="stat-label"><i>审</i> 待审核广告</div>
                <div class="stat-value"><%= Fmt.integer(summary.get("pending_campaigns")) %></div>
                <div class="stat-note">在投 <b><%= Fmt.integer(summary.get("active_campaigns")) %></b> 个 · 已驳回 <%= Fmt.integer(summary.get("rejected_campaigns")) %> 个</div>
            </div>
            <div class="stat">
                <div class="stat-label"><i>曝</i> 今日曝光 / 点击</div>
                <div class="stat-value"><%= Fmt.integer(summary.get("today_impressions")) %> <span style="font-size:14px;color:#94a3b8;font-weight:500">/ <%= Fmt.integer(summary.get("today_clicks")) %></span></div>
                <div class="stat-note">CTR <b><%= Fmt.ctr(summary.get("today_clicks"), summary.get("today_impressions")) %></b> · 累计曝光 <%= Fmt.compact(summary.get("total_impressions")) %></div>
            </div>
            <div class="stat teal">
                <div class="stat-label"><i>¥</i> 今日广告消耗</div>
                <div class="stat-value">¥<%= Fmt.money(summary.get("today_spend")) %></div>
                <div class="stat-note">累计投放消耗 ¥<%= Fmt.money(summary.get("total_spent")) %></div>
            </div>
            <div class="stat purple">
                <div class="stat-label"><i>结</i> 待结算媒体收入</div>
                <div class="stat-value">¥<%= Fmt.money(summary.get("unsettled_income")) %></div>
                <div class="stat-note">对应平台服务费 ¥<%= Fmt.money(summary.get("unsettled_fee")) %></div>
            </div>
        </div>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">近 7 日流量与消耗</h2>
                        <p class="card-sub">曝光与点击来自媒体回传，消耗来自行为计费记录</p>
                    </div>
                    <a class="link tiny" href="<%= ctx %>/admin/campaigns?status=ALL">查看全部广告 →</a>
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
                        <h2 class="card-title">待审核队列</h2>
                        <p class="card-sub">按提交时间从早到晚排列</p>
                    </div>
                    <span class="tag tag-amber"><%= pending.size() %> 条待处理</span>
                </div>
                <div class="card-body">
                    <% if (pending.isEmpty()) { %>
                    <div class="empty"><b>审核队列很干净</b>当前没有等待审核的广告素材。</div>
                    <% } else { %>
                    <div class="list">
                        <% for (Map<String, Object> c : pending) { %>
                        <div class="pending-item">
                            <div class="hero-thumb">
                                <% if (c.get("image_url") != null && !String.valueOf(c.get("image_url")).isEmpty()) { %>
                                <img src="<%= Html.attr(c.get("image_url")) %>" alt="">
                                <% } %>
                            </div>
                            <div class="pending-body">
                                <a class="pending-title" href="<%= ctx %>/admin/campaign?id=<%= c.get("id") %>"><%= Html.esc(c.get("name")) %></a>
                                <span class="pending-sub"><%= Html.esc(c.get("merchant_name")) %> · <%= Html.esc(c.get("category")) %> · 预算 ¥<%= Fmt.money(c.get("budget_total")) %></span>
                            </div>
                            <a class="btn btn-sm btn-ghost" href="<%= ctx %>/admin/campaign?id=<%= c.get("id") %>">审核</a>
                        </div>
                        <% } %>
                    </div>
                    <% } %>
                </div>
                <div class="card-foot">
                    <span>新广告由电商网站提交或投放商在平台创建</span>
                    <a class="link" href="<%= ctx %>/admin/campaigns">全部广告 →</a>
                </div>
            </section>
        </div>

        <div class="grid grid-2 section-gap">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">媒体流量与收益</h2>
                        <p class="card-sub">按媒体会员汇总广告请求、曝光、点击与媒体分成</p>
                    </div>
                    <span class="tag"><%= summary.get("media_members") %> 家媒体会员</span>
                </div>
                <div class="table-wrap">
                    <table class="data">
                        <thead>
                        <tr>
                            <th>媒体会员</th>
                            <th>请求</th>
                            <th>曝光</th>
                            <th>点击</th>
                            <th>媒体收入</th>
                        </tr>
                        </thead>
                        <tbody>
                        <% for (Map<String, Object> m : mediaStats) { %>
                        <tr>
                            <td>
                                <div class="cell-main"><%= Html.esc(m.get("name")) %></div>
                                <span class="cell-sub">成员 ID #<%= m.get("id") %></span>
                            </td>
                            <td class="num"><%= Fmt.integer(m.get("requests")) %></td>
                            <td class="num"><%= Fmt.integer(m.get("impressions")) %></td>
                            <td class="num"><%= Fmt.integer(m.get("clicks")) %></td>
                            <td class="num strong">¥<%= Fmt.money(m.get("income")) %></td>
                        </tr>
                        <% } %>
                        </tbody>
                    </table>
                </div>
            </section>

            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">最近审核动态</h2>
                        <p class="card-sub">审核记录会进入广告素材的完整历史</p>
                    </div>
                </div>
                <div class="card-body">
                    <% if (audits.isEmpty()) { %>
                    <div class="empty"><b>暂无审核记录</b>审核操作会显示在这里。</div>
                    <% } else { %>
                    <div class="list">
                        <% for (Map<String, Object> a : audits) {
                            String action = String.valueOf(a.get("action"));
                            String badgeClass = "APPROVED".equals(action) ? "b-active" : ("REJECTED".equals(action) ? "b-rejected" : "b-pending");
                            String actionLabel = "APPROVED".equals(action) ? "审核通过" : ("REJECTED".equals(action) ? "审核驳回" : ("RESUBMITTED".equals(action) ? "修改重提" : action));
                        %>
                        <div class="list-item">
                            <span class="icon-box">✓</span>
                            <div class="list-body">
                                <a class="list-title" href="<%= ctx %>/admin/campaign?id=<%= a.get("campaign_id") %>"><%= Html.esc(a.get("campaign_name")) %></a>
                                <span class="list-sub"><%= Html.esc(a.get("admin_name") == null ? "投放商" : a.get("admin_name")) %> · <%= Fmt.dateTime(a.get("created_at")) %></span>
                            </div>
                            <span class="badge <%= badgeClass %>"><%= actionLabel %></span>
                        </div>
                        <% } %>
                    </div>
                    <% } %>
                </div>
            </section>
        </div>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>

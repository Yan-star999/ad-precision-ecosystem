<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> c = (Map<String, Object>) request.getAttribute("campaign");
    Map<String, Object> perf = (Map<String, Object>) request.getAttribute("perf");
    List<Map<String, Object>> audits = (List<Map<String, Object>>) request.getAttribute("audits");
    List<Map<String, Object>> daily = (List<Map<String, Object>>) request.getAttribute("dailySeries");
    String ctx = request.getContextPath();
    String status = String.valueOf(c.get("status"));
    String label = switch (status) {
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
    int pct = total != null && spent != null && total.compareTo(java.math.BigDecimal.ZERO) > 0
            ? Math.min(100, spent.multiply(new java.math.BigDecimal("100")).divide(total, 0, java.math.RoundingMode.HALF_UP).intValue()) : 0;
    boolean canLaunch = "APPROVED".equals(status) || "PAUSED".equals(status);
    boolean canPause = "ACTIVE".equals(status);
    boolean canBudget = "APPROVED".equals(status) || "ACTIVE".equals(status) || "PAUSED".equals(status) || "COMPLETED".equals(status);
    request.setAttribute("pageTitle", c.get("name"));
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/advertiser-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow"><a href="<%= ctx %>/advertiser/campaigns">我的广告</a> / #<%= c.get("id") %></div>
                <h1 class="page-title"><%= Html.esc(c.get("name")) %></h1>
                <p class="page-sub"><%= Html.esc(c.get("product_name")) %> · <%= "ECOMMERCE".equals(c.get("source")) ? "由电商网站提交" : "由投放商在平台创建" %></p>
            </div>
            <div class="head-actions">
                <span class="badge <%= badgeClass %>"><%= label %></span>
                <a class="btn btn-ghost" href="<%= ctx %>/advertiser/campaigns">返回列表</a>
                <a class="btn btn-primary" href="<%= ctx %>/advertiser/campaign/new">＋ 新建广告</a>
            </div>
        </div>

        <% if ("REJECTED".equals(status) && c.get("audit_remark") != null) { %>
        <div class="flash flash-error">
            <div><strong>审核驳回：</strong><%= Html.esc(c.get("audit_remark")) %>。请修改素材后重新提交审核。</div>
        </div>
        <% } %>
        <% if ("APPROVED".equals(status)) { %>
        <div class="alert-box blue" style="margin-bottom:18px">
            广告已通过平台审核，目前尚未启动。点击右侧「启动投放」后，广告才会进入媒体广告位参与精准匹配。
        </div>
        <% } %>
        <% if ("COMPLETED".equals(status)) { %>
        <div class="alert-box" style="margin-bottom:18px">
            广告预算已消耗完并自动停止投放。追加预算后广告会恢复为「待投放」，需要再次点击启动投放。
        </div>
        <% } %>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">广告素材</h2>
                        <p class="card-sub">媒体按访客兴趣匹配后展示的创意内容</p>
                    </div>
                    <span class="tag tag-blue"><%= Html.esc(c.get("category")) %></span>
                </div>
                <div class="card-body">
                    <div class="creative">
                        <div class="creative-img">
                            <% if (c.get("image_url") != null && !String.valueOf(c.get("image_url")).isEmpty()) { %>
                            <img src="<%= Html.attr(c.get("image_url")) %>" alt="广告素材">
                            <% } else { %>
                            <div class="empty"><b>没有图片素材</b>媒体将仅展示标题和副标题</div>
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
                    <div class="performance-row">
                        <div class="performance-chip"><span>曝光</span><b><%= Fmt.integer(perf.get("impressions")) %></b></div>
                        <div class="performance-chip"><span>点击</span><b><%= Fmt.integer(perf.get("clicks")) %></b></div>
                        <div class="performance-chip"><span>CTR</span><b><%= Fmt.ctr(perf.get("clicks"), perf.get("impressions")) %></b></div>
                        <div class="performance-chip"><span>消耗</span><b>¥<%= Fmt.money(perf.get("spend")) %></b></div>
                    </div>
                </div>
            </section>

            <div class="stack">
                <section class="card">
                    <div class="card-head">
                        <h2 class="card-title">投放控制</h2>
                        <span class="badge <%= badgeClass %>"><%= label %></span>
                    </div>
                    <div class="card-body">
                        <div class="budget-cell" style="margin-bottom:18px">
                            <div class="budget-meta"><span>预算使用 <%= pct %>%</span><b>¥<%= Fmt.money(spent) %> / ¥<%= Fmt.money(total) %></b></div>
                            <div class="progress"><i style="width:<%= pct %>%"></i></div>
                        </div>

                        <div class="action-row" style="margin-bottom:16px">
                            <% if (canLaunch) { %>
                            <form class="inline-form" method="post" action="<%= ctx %>/advertiser/campaign/action">
                                <input type="hidden" name="campaignId" value="<%= c.get("id") %>">
                                <input type="hidden" name="action" value="start">
                                <button class="btn btn-primary" type="submit"><%= "PAUSED".equals(status) ? "恢复投放" : "启动投放" %></button>
                            </form>
                            <% } %>
                            <% if (canPause) { %>
                            <form class="inline-form" method="post" action="<%= ctx %>/advertiser/campaign/action"
                                  onsubmit="return confirm('确认暂停投放？暂停后媒体将不再召回这条广告。');">
                                <input type="hidden" name="campaignId" value="<%= c.get("id") %>">
                                <input type="hidden" name="action" value="pause">
                                <button class="btn btn-ghost" type="submit">暂停投放</button>
                            </form>
                            <% } %>
                            <% if ("PENDING".equals(status)) { %><span class="tag tag-amber">等待管理员审核</span><% } %>
                            <% if ("REJECTED".equals(status)) { %><span class="tag tag-rose">请修改素材后重提</span><% } %>
                            <% if ("COMPLETED".equals(status)) { %><span class="tag tag-purple">预算已耗尽</span><% } %>
                        </div>

                        <% if (canBudget) { %>
                        <form method="post" action="<%= ctx %>/advertiser/campaign/action" class="action-row" style="margin-bottom:18px">
                            <input type="hidden" name="campaignId" value="<%= c.get("id") %>">
                            <input type="hidden" name="action" value="budget">
                            <input class="input" name="amount" type="number" min="0.01" step="0.01" placeholder="追加预算金额（元）" style="flex:1;min-width:150px" required>
                            <button class="btn btn-teal" type="submit">追加预算</button>
                        </form>
                        <% } %>

                        <div class="kv-grid">
                            <div class="kv-item"><span>计费模式</span><b><%= Html.esc(c.get("billing_model")) %> · ¥<%= Fmt.money(c.get("bid_amount")) %><%= "CPM".equals(c.get("billing_model")) ? " / 千次曝光" : " / 次点击" %></b></div>
                            <div class="kv-item"><span>素材分类</span><b><%= Html.esc(c.get("category")) %></b></div>
                            <div class="kv-item"><span>提交时间</span><b><%= Fmt.dateTime(c.get("submitted_at")) %></b></div>
                            <div class="kv-item"><span>审核时间</span><b><%= c.get("reviewed_at") == null ? "—" : Fmt.dateTime(c.get("reviewed_at")) %></b></div>
                            <div class="kv-item"><span>首次启动</span><b><%= c.get("launched_at") == null ? "尚未启动" : Fmt.dateTime(c.get("launched_at")) %></b></div>
                            <div class="kv-item"><span>归属电商会员</span><b><%= Html.esc(c.get("ecommerce_name")) %></b></div>
                        </div>
                    </div>
                    <div class="card-foot">
                        <span>预算耗尽后广告自动变为「已完成」；追加预算可再次投放。</span>
                    </div>
                </section>

                <section class="card">
                    <div class="card-head"><h2 class="card-title">审核与操作历史</h2></div>
                    <div class="card-body">
                        <% if (audits == null || audits.isEmpty()) { %>
                        <div class="empty"><b>暂无审核记录</b>管理员审核后会显示在这里。</div>
                        <% } else { %>
                        <div class="list">
                            <% for (Map<String, Object> a : audits) {
                                String action = String.valueOf(a.get("action"));
                                String actionLabel = "APPROVED".equals(action) ? "审核通过" : ("REJECTED".equals(action) ? "审核驳回" : ("RESUBMITTED".equals(action) ? "修改重提" : action));
                                String bcl = "APPROVED".equals(action) ? "b-active" : ("REJECTED".equals(action) ? "b-rejected" : "b-pending");
                            %>
                            <div class="list-item">
                                <div class="list-body">
                                    <span class="list-title"><%= actionLabel %></span>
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

        <% if ("REJECTED".equals(status)) { %>
        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">修改素材并重新提交审核</h2>
                    <p class="card-sub">提交后广告回到待审核状态，平台管理员会重新审核。审核通过后需要再次启动投放。</p>
                </div>
                <span class="badge b-rejected">已驳回</span>
            </div>
            <div class="card-body">
                <form method="post" action="<%= ctx %>/advertiser/campaign/action">
                    <input type="hidden" name="campaignId" value="<%= c.get("id") %>">
                    <input type="hidden" name="action" value="resubmit">
                    <div class="form-grid">
                        <div class="field">
                            <label>创意标题 <span class="req">*</span></label>
                            <input class="input" name="title" maxlength="120" value="<%= Html.attr(c.get("title")) %>" required>
                        </div>
                        <div class="field">
                            <label>副标题</label>
                            <input class="input" name="subtitle" maxlength="255" value="<%= Html.attr(c.get("subtitle")) %>">
                        </div>
                        <div class="field">
                            <label>素材图片地址</label>
                            <input class="input" name="imageUrl" maxlength="500" value="<%= Html.attr(c.get("image_url")) %>" placeholder="/ecommerce/assets/img/products/phone.svg">
                            <span class="hint">支持 http(s) 地址或以 / 开头的站内路径。</span>
                        </div>
                        <div class="field">
                            <label>落地页地址 <span class="req">*</span></label>
                            <input class="input" name="landingUrl" maxlength="500" value="<%= Html.attr(c.get("landing_url")) %>" required>
                        </div>
                        <div class="field">
                            <label>总预算（元） <span class="req">*</span></label>
                            <input class="input" name="budgetTotal" type="number" min="0.01" step="0.01" value="<%= Fmt.money(total) %>" required>
                        </div>
                        <div class="field">
                            <label>计费模式 <span class="req">*</span></label>
                            <select class="select" name="billingModel">
                                <option value="CPM" <%= "CPM".equals(c.get("billing_model")) ? "selected" : "" %>>CPM · 千次曝光计费</option>
                                <option value="CPC" <%= "CPC".equals(c.get("billing_model")) ? "selected" : "" %>>CPC · 点击计费</option>
                            </select>
                        </div>
                        <div class="field">
                            <label>出价（元） <span class="req">*</span></label>
                            <input class="input" name="bidAmount" type="number" min="0.0001" step="0.01" value="<%= Fmt.money(c.get("bid_amount")) %>" required>
                            <span class="hint">CPM 为千次曝光出价，CPC 为单次点击出价。</span>
                        </div>
                    </div>
                    <div class="form-actions">
                        <button class="btn btn-primary" type="submit">重新提交审核</button>
                        <a class="btn btn-ghost" href="<%= ctx %>/advertiser/campaigns">暂不修改</a>
                    </div>
                </form>
            </div>
        </section>
        <% } %>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">本广告近 7 日表现</h2>
                    <p class="card-sub">曝光、点击与消耗趋势</p>
                </div>
            </div>
            <div class="card-body">
                <div class="trend-chart" role="img" aria-label="本广告近7日趋势">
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
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>

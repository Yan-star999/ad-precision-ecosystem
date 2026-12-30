<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.common.util.Fmt, com.adcloud.common.util.Html" %>
<%
    List<Map<String, Object>> logs = (List<Map<String, Object>>) request.getAttribute("logs");
    Map<String, Object> summary = (Map<String, Object>) request.getAttribute("summary");
    String ctx = request.getContextPath();
    String visitorKey = String.valueOf(request.getAttribute("visitorKey"));
    Map<String, Object> shopper = (Map<String, Object>) request.getAttribute("currentShopper");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<jsp:include page="/WEB-INF/jsp/fragments/header.jspf"/>
<main class="page-main">
    <div class="wrap">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <span class="eyebrow">My Footprints</span>
                <h1 class="page-title">我的浏览足迹</h1>
                <p class="page-sub">这是电商站自己数据库中的浏览记录。每次浏览都会立即调用广告平台行为接口，用于更新广告平台上的兴趣档案；报告状态也一并保存在这里。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-primary" href="<%= ctx %>/">继续逛逛</a>
            </div>
        </div>

        <div class="stats-row">
            <div class="stat-card">
                <div class="label">累计浏览行为</div>
                <div class="value"><%= summary == null ? 0 : Fmt.integer(summary.get("total")) %></div>
                <div class="note">当前访客标识下的全部记录</div>
            </div>
            <div class="stat-card">
                <div class="label">成功同步广告平台</div>
                <div class="value" style="color:var(--green)"><%= summary == null ? 0 : Fmt.integer(summary.get("success")) %></div>
                <div class="note">广告平台已实时入档</div>
            </div>
            <div class="stat-card">
                <div class="label">同步失败</div>
                <div class="value" style="color:<%= summary != null && Fmt.number(summary.get("failed")) > 0 ? "var(--red)" : "var(--muted)" %>"><%= summary == null ? 0 : Fmt.integer(summary.get("failed")) %></div>
                <div class="note">平台暂不可用时仍保留本地记录</div>
            </div>
            <div class="stat-card">
                <div class="label">跨站访客标识</div>
                <div class="value" style="font-size:14px;font-family:var(--mono);margin-top:13px"><%= Html.esc(visitorKey) %></div>
                <div class="note"><%= shopper != null ? "账号 " + Html.esc(shopper.get("username")) : "游客 Cookie 身份" %></div>
            </div>
        </div>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">最近浏览记录</h2>
                        <p class="card-sub">最近 100 条；点击商品名可以再次进入详情并刷新兴趣权重</p>
                    </div>
                    <span class="tag"><%= logs == null ? 0 : logs.size() %> 条</span>
                </div>
                <div class="card-body">
                    <% if (logs == null || logs.isEmpty()) { %>
                    <div class="empty">
                        <b>还没有浏览记录</b>
                        去商城首页挑选一件商品，打开详情页后这里就会出现浏览行为与广告平台同步状态。
                        <div style="margin-top:14px"><a class="btn btn-primary" href="<%= ctx %>/">去逛逛</a></div>
                    </div>
                    <% } else { %>
                    <div class="timeline">
                        <% for (Map<String, Object> log : logs) {
                            String eventType = String.valueOf(log.get("event_type"));
                            String eventLabel = switch (eventType) {
                                case "VIEW" -> "浏览";
                                case "SEARCH" -> "搜索";
                                case "FAVORITE" -> "收藏";
                                case "CART" -> "加购";
                                case "PURCHASE" -> "购买";
                                default -> eventType;
                            };
                            boolean ok = "SUCCESS".equals(log.get("report_status"));
                        %>
                        <div class="timeline-item">
                            <span class="timeline-icon"><%= eventLabel.substring(0, 1) %></span>
                            <div class="timeline-body">
                                <a class="timeline-title" href="<%= ctx %>/product?id=<%= log.get("product_id") %>"><%= Html.esc(log.get("product_name")) %></a>
                                <span class="timeline-sub">
                                    <span class="tag tag-brand" style="margin-right:5px"><%= Html.esc(log.get("category_name")) %></span>
                                    <%= eventLabel %> · <%= Fmt.shortDate(log.get("created_at")) %> ·
                                    <span style="color:<%= ok ? "var(--green)" : "var(--red)" %>"><%= ok ? "已同步广告平台" : "同步失败" %></span>
                                </span>
                            </div>
                            <span class="status <%= ok ? "s-active" : "s-rejected" %>"><%= ok ? "已上报" : "待重试" %></span>
                        </div>
                        <% } %>
                    </div>
                    <% } %>
                </div>
                <div class="card-foot">本地记录不会直接写入广告平台数据库，广告平台通过 API 单独保存行为与兴趣。</div>
            </section>

            <div class="stack">
                <section class="card">
                    <div class="card-head"><h2 class="card-title">查看精准广告</h2></div>
                    <div class="card-body">
                        <p class="tiny muted" style="line-height:1.8;margin-bottom:14px">带着当前访客标识打开媒体站点，媒体会把标识传给广告平台，平台根据你在商城的浏览兴趣返回相关广告。</p>
                        <div class="form-stack" style="margin-top:0">
                            <a class="btn btn-primary btn-block" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewNews")) %>">晨星新闻 · 顶部与侧边广告</a>
                            <a class="btn btn-ghost btn-block" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewFeed")) %>">闪光微博 · 信息流广告</a>
                            <a class="btn btn-ghost btn-block" target="_blank" rel="noopener" href="<%= Html.attr(request.getAttribute("previewVideo")) %>">映界视频 · 视频前贴片</a>
                        </div>
                    </div>
                </section>
                <section class="card">
                    <div class="card-head"><h2 class="card-title">为什么我看到的广告会变？</h2></div>
                    <div class="card-body">
                        <div class="kv-list">
                            <div class="kv"><span>浏览数码商品</span><b>数码权重上升</b></div>
                            <div class="kv"><span>浏览美妆商品</span><b>美妆权重上升</b></div>
                            <div class="kv"><span>收藏 / 加购 / 购买</span><b>分别计 2 / 3 / 5 分</b></div>
                            <div class="kv"><span>媒体请求广告</span><b>只返回匹配分类的广告</b></div>
                        </div>
                        <div class="alert alert-info" style="margin-top:15px">同一浏览器里，兴趣会随浏览实时变化；切换账号或清除 Cookie 后，访客标识会变化，看到的结果也会不同。</div>
                    </div>
                </section>
            </div>
        </div>
    </div>
</main>
<jsp:include page="/WEB-INF/jsp/fragments/footer.jspf"/>

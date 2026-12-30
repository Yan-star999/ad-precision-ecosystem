<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    List<Map<String, Object>> profiles = (List<Map<String, Object>>) request.getAttribute("profiles");
    String q = (String) request.getAttribute("q");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "兴趣档案");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Interest Profiles</div>
                <h1 class="page-title">用户兴趣档案</h1>
                <p class="page-sub">平台根据电商网站实时上报的行为累积兴趣权重。管理员可以查看档案、调整权重、删除分类，或按历史行为一键重建。</p>
            </div>
            <div class="head-actions">
                <form method="get" action="<%= ctx %>/admin/interest" class="action-row">
                    <input class="input" name="userKey" placeholder="手动输入访客标识" style="width:190px" required pattern="[A-Za-z0-9_.@\-]{1,64}">
                    <button class="btn btn-ghost" type="submit">打开档案</button>
                </form>
            </div>
        </div>

        <form class="filter-row" method="get" action="<%= ctx %>/admin/interests">
            <div class="search-box">
                <svg viewBox="0 0 24 24"><circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/></svg>
                <input name="q" value="<%= Html.attr(q) %>" placeholder="搜索访客标识，例如 u_demo_lin…">
            </div>
            <button class="btn btn-primary" type="submit">搜索档案</button>
            <% if (q != null && !q.isEmpty()) { %><a class="btn btn-ghost" href="<%= ctx %>/admin/interests">清除</a><% } %>
        </form>

        <div class="grid grid-3" style="margin-bottom:18px">
            <div class="card card-pad">
                <div class="stat-label"><i>1</i> 实时入档</div>
                <p class="tiny muted" style="margin-top:8px">电商站每上报一次商品浏览，平台立即写入 <span class="code">user_behavior</span>，并累加对应分类权重。</p>
            </div>
            <div class="card card-pad">
                <div class="stat-label"><i>2</i> 精准召回</div>
                <p class="tiny muted" style="margin-top:8px">媒体带用户标识请求广告时，平台按分类权重召回匹配分类的在投广告，不返回无关素材。</p>
            </div>
            <div class="card card-pad">
                <div class="stat-label"><i>3</i> 人工维护</div>
                <p class="tiny muted" style="margin-top:8px">管理员可以手动修正权重，或执行“按行为重建”；重建会覆盖手动权重。</p>
            </div>
        </div>

        <section class="card">
            <div class="card-head">
                <div>
                    <h2 class="card-title">档案列表</h2>
                    <p class="card-sub">按最近更新时间倒序，最多显示 200 个档案</p>
                </div>
                <span class="tag"><%= profiles == null ? 0 : profiles.size() %> 个档案</span>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead>
                    <tr>
                        <th>访客标识</th>
                        <th>兴趣摘要（分类 · 权重）</th>
                        <th>分类数</th>
                        <th>总权重</th>
                        <th>最近更新</th>
                        <th></th>
                    </tr>
                    </thead>
                    <tbody>
                    <% if (profiles == null || profiles.isEmpty()) { %>
                    <tr><td colspan="6"><div class="empty"><b>没有找到兴趣档案</b>电商站上报浏览行为或媒体带 uid 请求广告后，档案会自动出现。</div></td></tr>
                    <% } else { for (Map<String, Object> p : profiles) { %>
                    <tr>
                        <td>
                            <div class="cell-main mono"><%= Html.esc(p.get("user_key")) %></div>
                            <span class="cell-sub">跨站访客标识</span>
                        </td>
                        <td style="max-width:420px">
                            <div class="tiny muted"><%= Html.esc(p.get("summary")) %></div>
                        </td>
                        <td class="num"><%= Fmt.integer(p.get("category_count")) %></td>
                        <td class="num strong"><%= Fmt.decimal(p.get("total_weight"), 2) %></td>
                        <td class="num"><%= Fmt.shortDate(p.get("updated_at")) %></td>
                        <td><a class="btn btn-sm btn-ghost" href="<%= ctx %>/admin/interest?userKey=<%= java.net.URLEncoder.encode(String.valueOf(p.get("user_key")), java.nio.charset.StandardCharsets.UTF_8) %>">维护档案</a></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>

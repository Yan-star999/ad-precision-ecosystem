<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    String userKey = (String) request.getAttribute("userKey");
    Map<String, Object> summary = (Map<String, Object>) request.getAttribute("summary");
    Map<String, Object> behaviorSummary = (Map<String, Object>) request.getAttribute("behaviorSummary");
    List<Map<String, Object>> interests = (List<Map<String, Object>>) request.getAttribute("interests");
    List<Map<String, Object>> behaviors = (List<Map<String, Object>>) request.getAttribute("behaviors");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "兴趣档案 · " + userKey);
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow"><a href="<%= ctx %>/admin/interests">兴趣档案</a> / 详细维护</div>
                <h1 class="page-title mono" style="font-size:26px"><%= Html.esc(userKey) %></h1>
                <p class="page-sub">这个访客在电商网站的商品浏览、收藏、加购等行为都会被折算成兴趣权重，并在媒体站点请求广告时用于分类匹配。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-ghost" href="<%= ctx %>/admin/interests">返回档案列表</a>
            </div>
        </div>

        <div class="stats">
            <div class="stat">
                <div class="stat-label"><i>类</i> 兴趣分类数</div>
                <div class="stat-value"><%= summary == null ? 0 : Fmt.integer(summary.get("category_count")) %></div>
                <div class="stat-note">当前档案中共有这些分类</div>
            </div>
            <div class="stat teal">
                <div class="stat-label"><i>权</i> 总兴趣权重</div>
                <div class="stat-value"><%= summary == null ? "0" : Fmt.decimal(summary.get("total_weight"), 2) %></div>
                <div class="stat-note">权重越高，分类内广告排序越靠前</div>
            </div>
            <div class="stat amber">
                <div class="stat-label"><i>行</i> 历史行为条数</div>
                <div class="stat-value"><%= behaviorSummary == null ? 0 : Fmt.integer(behaviorSummary.get("total")) %></div>
                <div class="stat-note">最近行为 <%= behaviorSummary == null || behaviorSummary.get("last_occurred_at") == null ? "—" : Fmt.shortDate(behaviorSummary.get("last_occurred_at")) %></div>
            </div>
            <div class="stat purple">
                <div class="stat-label"><i>更</i> 最近更新时间</div>
                <div class="stat-value" style="font-size:18px"><%= summary == null || summary.get("updated_at") == null ? "暂无档案记录" : Fmt.dateTime(summary.get("updated_at")) %></div>
                <div class="stat-note">访问媒体广告位时使用最新兴趣</div>
            </div>
        </div>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <div>
                        <h2 class="card-title">兴趣权重维护</h2>
                        <p class="card-sub">修改权重后立即影响带该访客标识的广告召回</p>
                    </div>
                </div>
                <div class="table-wrap">
                    <table class="data">
                        <thead><tr><th>兴趣分类</th><th>行为次数</th><th>权重</th><th>更新时间</th><th></th></tr></thead>
                        <tbody>
                        <% if (interests == null || interests.isEmpty()) { %>
                        <tr><td colspan="5"><div class="empty"><b>当前没有兴趣记录</b>可以手动添加一个分类，或等待电商站新的行为上报。</div></td></tr>
                        <% } else { for (Map<String, Object> item : interests) { %>
                        <tr>
                            <td><span class="tag tag-blue"><%= Html.esc(item.get("category")) %></span></td>
                            <td class="num"><%= Fmt.integer(item.get("event_count")) %></td>
                            <td>
                                <form class="action-row" method="post" action="<%= ctx %>/admin/interest">
                                    <input type="hidden" name="action" value="save">
                                    <input type="hidden" name="userKey" value="<%= Html.attr(userKey) %>">
                                    <input type="hidden" name="category" value="<%= Html.attr(item.get("category")) %>">
                                    <input class="input" name="weight" type="number" step="0.01" min="0.01" max="1000000" style="width:100px;min-height:32px;padding:5px 8px" value="<%= Fmt.money(item.get("weight")) %>" required>
                                    <button class="btn btn-sm btn-ghost" type="submit">保存</button>
                                </form>
                            </td>
                            <td class="num tiny"><%= Fmt.shortDate(item.get("updated_at")) %></td>
                            <td>
                                <form class="inline-form" method="post" action="<%= ctx %>/admin/interest"
                                      onsubmit="return confirm('确认删除兴趣分类【<%= Html.attr(item.get("category")) %>】？删除后该分类不会参与广告匹配。');">
                                    <input type="hidden" name="action" value="delete">
                                    <input type="hidden" name="userKey" value="<%= Html.attr(userKey) %>">
                                    <input type="hidden" name="category" value="<%= Html.attr(item.get("category")) %>">
                                    <button class="btn btn-sm btn-danger" type="submit">删除</button>
                                </form>
                            </td>
                        </tr>
                        <% } } %>
                        </tbody>
                    </table>
                </div>
            </section>

            <div class="stack">
                <section class="card">
                    <div class="card-head"><h2 class="card-title">手动添加 / 覆盖分类</h2></div>
                    <div class="card-body">
                        <form method="post" action="<%= ctx %>/admin/interest" class="stack" style="gap:13px">
                            <input type="hidden" name="action" value="save">
                            <input type="hidden" name="userKey" value="<%= Html.attr(userKey) %>">
                            <div class="field">
                                <label>兴趣分类 <span class="req">*</span></label>
                                <input class="input" name="category" maxlength="50" placeholder="例如 数码 / 美妆 / 食品 / 运动" required>
                                <span class="hint">需与电商站商品分类、广告分类保持同一套命名。</span>
                            </div>
                            <div class="field">
                                <label>权重 <span class="req">*</span></label>
                                <input class="input" name="weight" type="number" step="0.01" min="0.01" max="1000000" value="1.00" required>
                                <span class="hint">若分类已存在，保存会直接覆盖原有权重。</span>
                            </div>
                            <button class="btn btn-primary" type="submit">保存兴趣分类</button>
                        </form>
                    </div>
                </section>

                <section class="card">
                    <div class="card-head"><h2 class="card-title">按行为重建档案</h2></div>
                    <div class="card-body">
                        <div class="alert-box" style="margin-bottom:13px">
                            重建会删除当前所有兴趣分类，并根据 <span class="code">user_behavior</span> 中保留的历史行为重新聚合权重。管理员手工修改过的权重也会被覆盖。
                        </div>
                        <form method="post" action="<%= ctx %>/admin/interest" onsubmit="return confirm('确认根据历史行为重建该访客的兴趣档案？手工调整的权重会被覆盖。');">
                            <input type="hidden" name="action" value="rebuild">
                            <input type="hidden" name="userKey" value="<%= Html.attr(userKey) %>">
                            <button class="btn btn-ghost" type="submit">根据历史行为重建</button>
                        </form>
                        <div class="hint" style="margin-top:10px">行为权重：浏览 1、搜索 0.5、收藏 2、加购 3、购买 5。</div>
                    </div>
                </section>
            </div>
        </div>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">最近行为明细</h2>
                    <p class="card-sub">只展示最近 100 条；历史行为是重建兴趣档案的依据</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>行为时间</th><th>事件类型</th><th>商品</th><th>分类</th><th>折算权重</th><th>商品 ID</th></tr></thead>
                    <tbody>
                    <% if (behaviors == null || behaviors.isEmpty()) { %>
                    <tr><td colspan="6"><div class="empty"><b>还没有商品行为</b>当该访客在电商网站浏览商品时，行为会实时出现在这里。</div></td></tr>
                    <% } else { for (Map<String, Object> b : behaviors) {
                        String et = String.valueOf(b.get("event_type"));
                        String etLabel = switch (et) {
                            case "VIEW" -> "浏览";
                            case "SEARCH" -> "搜索";
                            case "FAVORITE" -> "收藏";
                            case "CART" -> "加购";
                            case "PURCHASE" -> "购买";
                            default -> et;
                        };
                    %>
                    <tr>
                        <td class="num"><%= Fmt.dateTime(b.get("occurred_at")) %></td>
                        <td><span class="tag"><%= etLabel %></span></td>
                        <td><div class="cell-main"><%= Html.esc(b.get("product_name")) %></div><span class="cell-sub mono">event: <%= Html.esc(b.get("event_id")) %></span></td>
                        <td><span class="tag tag-blue"><%= Html.esc(b.get("category")) %></span></td>
                        <td class="num">+<%= Fmt.decimal(b.get("weight"), 1) %></td>
                        <td class="mono tiny"><%= Html.esc(b.get("product_id")) %></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>

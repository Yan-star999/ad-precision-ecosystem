<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.net.URLEncoder, java.nio.charset.StandardCharsets, com.adcloud.platform.util.Html" %>
<%
    String role = (String) request.getAttribute("role");
    String next = (String) request.getAttribute("next");
    String loginError = (String) request.getAttribute("loginError");
    String username = (String) request.getAttribute("username");
    if (role == null) role = "ADMIN";
    if (username == null) username = "";
    String ctx = request.getContextPath();
    String nextEncoded = URLEncoder.encode(next == null ? "" : next, StandardCharsets.UTF_8);
    String heading = "ADMIN".equals(role) ? "系统管理后台" : ("ADVERTISER".equals(role) ? "广告投放工作台" : "广告位提供者后台");
    String sub = "ADMIN".equals(role) ? "审核广告、管理会员与兴趣档案，掌握平台运行全貌。"
            : ("ADVERTISER".equals(role) ? "查看广告表现、调整预算，并启动或暂停你的广告投放。"
            : "管理媒体广告位，查看曝光点击与结算账单。");
    String demo = "ADMIN".equals(role) ? "admin / admin123"
            : ("ADVERTISER".equals(role) ? "xingye / merchant123 · shancha / merchant123"
            : "pub_news / pub123 · pub_feed / pub123 · pub_video / pub123");
%>
<!doctype html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>登录 · ADPULSE 智投</title>
    <link rel="stylesheet" href="<%= ctx %>/assets/css/platform.css">
</head>
<body>
<div class="auth-wrap">
    <section class="auth-left">
        <a class="brand" href="<%= ctx %>/">
            <span class="brand-mark">AD</span>
            <span class="brand-text"><b>ADPULSE</b><span>精准广告投放平台</span></span>
        </a>
        <div class="auth-copy">
            <span class="hero-kicker">One Ecosystem · Three Portals</span>
            <h1>让对的人，<br>在对的地方看见广告。</h1>
            <p>电商浏览行为实时汇入广告平台，媒体广告位带着访客标识前来请求。平台用真实兴趣匹配素材，用曝光与点击完成计费与结算，五个独立站点在这里协同工作。</p>
            <div class="auth-points">
                <span class="auth-point">独立数据库</span>
                <span class="auth-point">实时行为上报</span>
                <span class="auth-point">CPM / CPC 计费</span>
                <span class="auth-point">HMAC 接口签名</span>
                <span class="auth-point">广告审核流</span>
            </div>
        </div>
        <div class="auth-foot">ADPULSE 智投 · 多站点广告精准投放生态圈<br>JavaWeb · Maven · Tomcat 10.1 · MySQL</div>
    </section>

    <section class="auth-right">
        <div class="auth-card">
            <a class="brand" href="<%= ctx %>/">
                <span class="brand-mark">AD</span>
                <span class="brand-text"><b>ADPULSE</b><span>登录到工作台</span></span>
            </a>
            <h1 class="auth-heading"><%= heading %></h1>
            <p class="auth-sub"><%= sub %></p>

            <nav class="role-tabs" aria-label="选择登录角色">
                <a class="role-tab <%= "ADMIN".equals(role) ? "active" : "" %>"
                   href="<%= ctx %>/login?role=ADMIN&next=<%= nextEncoded %>">管理员</a>
                <a class="role-tab <%= "ADVERTISER".equals(role) ? "active" : "" %>"
                   href="<%= ctx %>/login?role=ADVERTISER&next=<%= nextEncoded %>">投放商</a>
                <a class="role-tab <%= "SLOT_PROVIDER".equals(role) ? "active" : "" %>"
                   href="<%= ctx %>/login?role=SLOT_PROVIDER&next=<%= nextEncoded %>">媒体合作方</a>
            </nav>

            <% if (loginError != null) { %>
            <div class="auth-error" style="margin-bottom:15px">
                <span>!</span><span><%= Html.esc(loginError) %></span>
            </div>
            <% } %>

            <form class="auth-form" method="post" action="<%= ctx %>/login">
                <input type="hidden" name="role" value="<%= Html.esc(role) %>">
                <input type="hidden" name="next" value="<%= Html.esc(next == null ? "" : next) %>">
                <div class="field">
                    <label for="username">登录账号</label>
                    <input class="input" id="username" name="username" type="text" value="<%= Html.esc(username) %>"
                           placeholder="请输入账号" autocomplete="username" required autofocus>
                </div>
                <div class="field">
                    <label for="password">密码</label>
                    <input class="input" id="password" name="password" type="password"
                           placeholder="请输入密码" autocomplete="current-password" required>
                </div>
                <button class="btn btn-primary btn-lg btn-block" type="submit">登录工作台</button>
            </form>

            <div class="demo-accounts">
                <b>演示账号（当前角色）</b>
                <code><%= demo %></code>
                <div class="auth-bottom" style="text-align:left;margin-top:8px">所有演示账号均为初始化数据，请在正式使用前修改密码。</div>
            </div>

            <div class="auth-bottom">
                还没有账号？请联系平台管理员开通。&nbsp; <a class="link" href="<%= ctx %>/">返回门户首页</a>
            </div>
        </div>
    </section>
</div>
</body>
</html>

<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.Map, com.adcloud.platform.util.Fmt" %>
<%
    Map<String, Object> stats = (Map<String, Object>) request.getAttribute("stats");
    String ctx = request.getContextPath();
%>
<!doctype html>
<html lang="zh-CN">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>ADPULSE 智投 · 多站点精准广告生态</title>
    <link rel="stylesheet" href="<%= ctx %>/assets/css/platform.css">
</head>
<body class="public">
<div class="public-wrap">
    <header class="landing-nav">
        <a class="brand" href="<%= ctx %>/">
            <span class="brand-mark">AD</span>
            <span class="brand-text"><b>ADPULSE</b><span>精准广告投放平台</span></span>
        </a>
        <nav class="landing-links">
            <a href="#roles">角色入口</a>
            <a href="#flow">生态流程</a>
            <a class="btn btn-outline-light btn-sm" href="<%= ctx %>/login">登录平台</a>
        </nav>
    </header>

    <section class="landing-hero">
        <div>
            <span class="hero-kicker">多站点 · 独立数据库 · 实时兴趣匹配</span>
            <h1 class="landing-title">让每一次浏览，<br>都成为下一次<em>心动</em>。</h1>
            <p class="landing-lead">
                电商网站实时上报商品浏览行为，广告平台构建用户兴趣档案；当用户打开新闻、信息流或视频网站时，
                媒体只需携带访客标识请求广告，平台就会返回真正相关的创意。五个站点独立建站、独立数据库，
                只通过签名的开放 API 连接。
            </p>
            <div class="landing-actions">
                <a class="btn btn-lg btn-dark-primary" href="<%= ctx %>/login?role=ADMIN">进入管理后台</a>
                <a class="btn btn-lg btn-outline-light" href="<%= ctx %>/login?role=ADVERTISER">投放商入口</a>
                <a class="btn btn-lg btn-outline-light" href="<%= ctx %>/login?role=SLOT_PROVIDER">媒体合作方入口</a>
            </div>
            <div class="landing-stats">
                <div class="landing-stat">
                    <b><%= stats == null || stats.get("members") == null ? "0" : Fmt.integer(stats.get("members")) %></b>
                    <span>活跃会员站点</span>
                </div>
                <div class="landing-stat">
                    <b><%= stats == null || stats.get("active_campaigns") == null ? "0" : Fmt.integer(stats.get("active_campaigns")) %></b>
                    <span>在投广告</span>
                </div>
                <div class="landing-stat">
                    <b><%= stats == null || stats.get("slots") == null ? "0" : Fmt.integer(stats.get("slots")) %></b>
                    <span>可用广告位</span>
                </div>
                <div class="landing-stat">
                    <b><%= stats == null || stats.get("impressions") == null ? "0" : Fmt.compact(stats.get("impressions")) %></b>
                    <span>累计曝光</span>
                </div>
            </div>
        </div>

        <div class="orbit-visual" aria-hidden="true">
            <svg class="orbit-connector" viewBox="0 0 470 470" fill="none">
                <circle cx="235" cy="235" r="152" stroke="rgba(96,165,250,.38)" stroke-dasharray="4 10"/>
                <circle cx="235" cy="235" r="92" stroke="rgba(94,234,212,.3)" stroke-dasharray="3 8"/>
                <path d="M235 83V143M235 327V387M83 235H143M327 235H387" stroke="rgba(148,163,184,.28)"/>
            </svg>
            <div class="orbit-card card-a">
                <div class="mini-label">E-commerce Signal</div>
                <div class="mini-title">正在浏览 · 星野 X1</div>
                <div class="mini-sub">商品行为实时写入平台兴趣档案</div>
                <div style="margin-top:10px">
                    <span class="orbit-pill pill-blue">数码 +1</span>
                    <span class="orbit-pill pill-green">已上报</span>
                </div>
            </div>
            <div class="orbit-card main">
                <div class="mini-label">Interest Profile</div>
                <div class="mini-title">u_demo_lin 的兴趣档案</div>
                <div style="margin-top:14px;display:grid;gap:10px">
                    <div>
                        <div style="display:flex;justify-content:space-between;color:#cbd5e1;font-size:11px"><span>数码</span><span>8.0</span></div>
                        <div style="height:6px;border-radius:99px;background:rgba(148,163,184,.16);margin-top:5px"><div style="height:100%;width:82%;border-radius:99px;background:linear-gradient(90deg,#38bdf8,#2563eb)"></div></div>
                    </div>
                    <div>
                        <div style="display:flex;justify-content:space-between;color:#cbd5e1;font-size:11px"><span>运动</span><span>1.0</span></div>
                        <div style="height:6px;border-radius:99px;background:rgba(148,163,184,.16);margin-top:5px"><div style="height:100%;width:14%;border-radius:99px;background:linear-gradient(90deg,#5eead4,#0d9488)"></div></div>
                    </div>
                </div>
            </div>
            <div class="orbit-card card-b">
                <div class="mini-label">Ad Request · Media</div>
                <div class="mini-title">携带 uid 请求广告位</div>
                <div class="mini-sub">平台命中「数码」兴趣，返回相关广告素材</div>
                <div style="margin-top:10px">
                    <span class="orbit-pill pill-violet">精准匹配</span>
                    <span class="orbit-pill pill-amber">曝光计费</span>
                </div>
            </div>
            <div class="orbit-card card-c">
                <div class="mini-label">Live</div>
                <div class="mini-title">5 个独立站点</div>
                <div class="mini-sub">电商 · 平台 · 新闻 · 信息流 · 视频</div>
            </div>
        </div>
    </section>

    <section id="roles" class="landing-section">
        <h2 class="landing-section-title">三类角色，一个投放闭环</h2>
        <p class="landing-section-sub">每个角色拥有独立工作台与权限边界，管理员负责生态治理，投放商负责广告经营，媒体合作方负责广告位与流量变现。</p>
        <div class="role-cards">
            <a class="role-card admin" href="<%= ctx %>/login?role=ADMIN">
                <span class="role-icon">⚙</span>
                <h3>系统管理员</h3>
                <p>管理电商与媒体会员、审核广告素材、维护用户兴趣档案，并查看平台曝光、点击与结算数据。</p>
                <span class="role-link">进入管理后台 →</span>
            </a>
            <a class="role-card advertiser" href="<%= ctx %>/login?role=ADVERTISER">
                <span class="role-icon">↗</span>
                <h3>广告投放商</h3>
                <p>属于电商商家的投放账号。查看提交的广告、审核结果与投放数据，启动/暂停投放、追加预算或修改素材重新提交。</p>
                <span class="role-link">进入投放工作台 →</span>
            </a>
            <a class="role-card publisher" href="<%= ctx %>/login?role=SLOT_PROVIDER">
                <span class="role-icon">▦</span>
                <h3>广告位提供者</h3>
                <p>属于媒体网站的广告位账号。管理广告位，查看曝光、点击、媒体收入与平台结算账单。</p>
                <span class="role-link">进入媒体合作方后台 →</span>
            </a>
        </div>
    </section>

    <section id="flow" class="landing-section">
        <h2 class="landing-section-title">数据只走接口，不共享数据库</h2>
        <p class="landing-section-sub">五个站点各自拥有独立数据库和后台，会员身份通过 API Key + HMAC-SHA256 签名鉴权。以下流程每个环节都有真实数据落库。</p>
        <div class="ecosystem-flow">
            <div class="flow-node">
                <b>① 电商浏览</b>
                <span>用户查看商品，电商站生成行为事件，实时调用平台行为接口。</span>
            </div>
            <div class="flow-node">
                <b>② 兴趣档案</b>
                <span>平台累加分类权重，形成可用于广告召回的实时兴趣档案。</span>
            </div>
            <div class="flow-node">
                <b>③ 媒体请求</b>
                <span>新闻 / 信息流 / 视频站携带访客标识与广告位编码请求广告。</span>
            </div>
            <div class="flow-node">
                <b>④ 精准召回</b>
                <span>平台只返回与兴趣分类匹配、审核通过且正在投放的广告。</span>
            </div>
            <div class="flow-node">
                <b>⑤ 曝光点击</b>
                <span>媒体回传曝光与点击，平台按 CPM / CPC 计费并生成结算单。</span>
            </div>
        </div>
    </section>

    <footer class="landing-footer">
        <span>ADPULSE 智投 · 多站点广告精准投放生态圈</span>
        <span>JavaWeb · Maven · Tomcat 10.1 · MySQL · 独立数据库与 WAR 部署</span>
    </footer>
</div>
</body>
</html>

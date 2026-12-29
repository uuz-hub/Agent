# 云枢智能助手

## 项目简介

云枢智能助手是一个可本地化部署的 AI 智能体平台，面向出游资讯查询、行程规划、办公文档处理和个人效率场景。项目由后端 Agent 服务和前端对话界面组成：后端基于 LangGraph / DeepAgents 编排模型、工具与子智能体，前端基于 Next.js 提供聊天、历史会话、文件预览和自定义主题能力。

平台支持接入 OpenAI 兼容的模型服务，通过工具调用完成联网搜索、文件读取、文档转换、Excel 生成、图片理解与生成等任务，并将生成文件上传到 MinIO 供浏览器下载。

## 核心功能

- **智能对话与任务执行**：支持多轮对话、任务拆解、工具调用、自动摘要压缩历史和子智能体协作。
- **联网搜索与资讯整理**：通过 Tavily 搜索网页信息，并将结果整理为摘要、文档或表格。
- **文档读取与转换**：读取 PPT、Word、Excel、PDF 等文件内容；支持先写 Markdown，再转换为 Word 或 PDF，适合生成图文报告。
- **Excel 自动生成**：通过专用 `excel-agent` 和 Excel MCP 工具创建工作簿、写入数据、设置格式并校验结果。
- **图片理解与生成**：支持读取图片内容，以及根据描述生成图片素材。
- **文件生成与下载**：Agent 生成的文本、表格、文档和图片会保存到共享文件目录，并上传 MinIO 生成浏览器可访问的下载链接。
- **前端交互与个性化**：支持会话历史、侧边栏、消息分支切换、文件/图片预览；支持在 `public/custom` 目录替换页面背景和图标。
- **稳定性与限速保护**：内置全局模型调用限速、TPM/RPM 窗口控制、429/503 自动重试和工具输出截断，适配复杂多步骤任务。

## 技术栈

- **Python 3.11+** - 主要开发语言，提供强大的异步支持和类型提示
- **MCP (Model Context Protocol)** - 模型上下文协议，实现模型与工具的安全交互
- **Agent Skill** - 可插拔的技能模块，支持动态加载与热更新
- **Docker & Docker Compose** - 容器化部署和编排，确保环境一致性
- **LangChain 生态**
  - **LangChain v1.0** - AI应用开发框架
  - **LangGraph** - 工作流编排
  - **LangSmith** - AI应用可观测性平台，提供追踪、评估和监控
  - **DeepAgent** - langchain生态下的深度Agent
  - **Agent-Chat-UI** - 现成的前端用户界面 
- **PostgreSQL** - 关系型数据库，存储应用数据和用户配置
- **MinIO** - 高性能对象存储服务，用于文件管理和存储
- **Redis** - 内存数据存储，提供缓存、会话管理和消息队列功能
- **SiliconFlow API** - 大模型服务提供商，支持LLM、VLM、图像生成等多种AI模型
- **Tavily Search** - 联网搜索服务，提供实时信息获取能力

## 目录结构

```text
agent/
├── main.py                    # LangGraph 入口，导出 agent graph
├── content/
│   ├── all_agent.py           # 主 Agent 组装（模型、工具、中间件、子 Agent）
│   ├── subagents/             # 子 Agent，例如 excel-agent
│   ├── mcps/                  # MCP 工具接入（Tavily、Excel MCP）
│   ├── middleware/            # 文件、MinIO、工具输出截断、执行等中间件
│   └── mytools/               # 自定义工具（文件读取、文档转换、图片等）
├── conn/                      # 模型客户端、限速闸门、MinIO 连接
├── base/                      # 配置和日志
├── utils/                     # 通用工具与流式输出
├── sub_projects/agent-chat-ui # 前端工程
├── docker-compose.yml         # 本地化部署编排
├── Dockerfile                 # 后端镜像
└── README.md                  # 项目说明与部署文档
```

## 服务组成

| 服务 | 容器名 | 默认端口 | 说明 |
| --- | --- | --- | --- |
| 前端 | `agent-frontend` | `3000` | Next.js 页面 |
| 后端 Agent | `dbr-agent` | `8080` | LangGraph API |
| MinIO | `agent-minio` | `9000` / 控制台 `9190` | 生成文件存储与下载 |
| PostgreSQL | `postgres` | 内部 5432 | 会话与检查点数据 |
| Redis | `agent-redis` | 内部 6379 | 运行缓存 |

## 启动前配置

1. 复制根目录的环境变量模板：
   ```powershell
   copy .env.example .env
   ```
2. 编辑 `.env`，至少填写以下真实配置：
   - `OPENAI_API_KEY`：模型服务 API Key
   - `MODEL_API_BASE_URL`、`BASE_LLM`、`BASE_VLM`、`IMAGE_MODEL`：模型服务地址和模型名
   - `TAVILY_SEARCH_KEY`：Tavily 搜索 Key
   - 如需启用 LangSmith Tracing，再填写 `LANGSMITH_API_KEY` 并设置 `LANGSMITH_TRACING=true`
3. `.env` 中其余 MinIO、数据库、限速参数可按需调整；`.env` 不要提交到 Git。
4. 本机访问保持 `HOST_IP=localhost`；局域网其他电脑访问时，把 `HOST_IP` 改成服务器实际局域网 IP。
5. 如需从其他电脑访问，请确认防火墙放行前端端口和后端端口（默认 3000、8080）。

## 启动与停止

在项目根目录执行：

```powershell
docker compose up -d --build
```

查看状态和日志：

```powershell
docker compose ps
docker compose logs -f agent
docker compose logs -f agent-chat-ui
```

停止服务（保留数据）：

```powershell
docker compose down
```

访问地址：

- 前端：`http://<HOST_IP>:3000`
- 后端 API：`http://<HOST_IP>:8080`

## 自定义页面图片

目录：

```text
sub_projects/agent-chat-ui/public/custom
```

- 图标：`icon.png`（也支持 ico/jpg/jpeg/webp/svg）
- 背景：`background.png`（也支持 jpg/jpeg/webp/gif/avif）

该目录已挂载到前端容器，替换图片后刷新页面即可，无需重新构建镜像。

## 日志与数据

- 后端日志：宿主机 `./logs/app.log`，单文件最大 10MB，保留 3 个历史文件。
- 生成文件：Docker 卷 `agent_files`（容器内 `/agent_files`）。
- MinIO 文件：Docker 卷 `minio_data`。
- 数据库：Docker 卷 `postgres_data`。
- Redis：Docker 卷 `redis_data`。

备份数据库：

```powershell
docker compose exec -T postgres pg_dump -U postgres postgres > backup.sql
```

恢复数据库：

```powershell
Get-Content backup.sql | docker compose exec -T postgres psql -U postgres -d postgres
```

备份生成文件卷（示例）：

```powershell
docker run --rm -v agent_agent_files:/data -v ${PWD}:/backup alpine tar czf /backup/agent_files.tar.gz -C /data .
```

## 安全说明

- 后端 CORS 只允许配置的前端地址访问；如修改前端端口或域名，请在 `docker-compose.yml` 的 `CORS_ALLOW_ORIGINS` 中同步修改。
- 当前未内置登录鉴权，建议仅在内网或本机使用；如需对外提供，请在前面增加 Nginx 鉴权或只开放指定 IP。
- 交付前请修改默认数据库密码、MinIO 密码和 Redis 密码，不要在公共仓库提交真实 `.env`。

## 离线/预构建镜像

目标机器无法联网构建时，在构建机执行：

```powershell
docker compose build
docker save agent:latest agent-ui:latest postgres:16 redis:6 minio/minio:RELEASE.2023-03-20T20-16-18Z -o agent-images.tar
```

在目标机器导入：

```powershell
docker load -i agent-images.tar
```

运行仍需能访问模型 API、Tavily 等外部服务；Excel MCP 依赖已预装进后端镜像，不依赖首次启动时联网下载。

## 常见问题

1. **前端打开但无法连接后端**：检查 `.env` 的 `HOST_IP` 是否为浏览器可访问的地址，以及后端 8080 端口是否放行。
2. **生成文件下载链接打不开**：确认 `MINIO_PUBLIC_ENDPOINT` 使用浏览器可访问的地址，MinIO 9000 端口已放行。
3. **模型调用 429**：检查 `.env` 中的 `LLM_RPM`、`LLM_TPM` 是否与账号实际额度匹配。
4. **后端启动慢**：首次导入图需要初始化 MCP 和模型配置，健康检查已留出 180 秒启动时间。

## 本地开发

```powershell
.\dev-backend.cmd
.\dev-frontend.cmd
```
## 致谢与引用

本项目在开发过程中参考和集成了以下优秀开源项目，特此致谢：

- **Agent Chat UI** - [langchain-ai/agent-chat-ui: 🦜💬 Web app for interacting with any LangGraph agent (PY & TS) via a chat interface.](https://github.com/langchain-ai/agent-chat-ui)
- **pptx-mcp** - [samos123/pptx-mcp: Create Slides with a simple MCP server using Python PPTX library](https://github.com/samos123/pptx-mcp)
- **excel-mcp-server** - [haris-musa/excel-mcp-server: A Model Context Protocol server for Excel file manipulation](https://github.com/haris-musa/excel-mcp-server)
- **martitdown** - [microsoft/markitdown: Python tool for converting files and office documents to Markdown.](https://github.com/microsoft/markitdown)

感谢以上项目作者的开源贡献，为社区提供了优质的技术方案。
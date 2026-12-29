FROM langchain/langgraph-api:3.11

# 安装系统包时避免交互式配置弹窗
ENV DEBIAN_FRONTEND=noninteractive

# 使用清华大学镜像源加速（兼容 Debian/Ubuntu 与 deb822 格式）
RUN set -eux; \
    for f in /etc/apt/sources.list /etc/apt/sources.list.d/*.sources; do \
        [ -f "$f" ] || continue; \
        sed -i \
            -e 's|deb.debian.org|mirrors.tuna.tsinghua.edu.cn|g' \
            -e 's|security.debian.org|mirrors.tuna.tsinghua.edu.cn|g' \
            -e 's|archive.ubuntu.com|mirrors.tuna.tsinghua.edu.cn|g' \
            -e 's|security.ubuntu.com|mirrors.tuna.tsinghua.edu.cn|g' \
            "$f"; \
    done

# 安装基础包、XeLaTeX 与中文字体
RUN apt-get update && apt-get install -y \
        curl \
        pandoc \
        texlive-xetex \
        texlive-latex-base \
        texlive-fonts-recommended \
        lmodern \
        fonts-wqy-microhei \
        fonts-wqy-zenhei \
        texlive-lang-chinese \
        fonts-noto-cjk \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# -- Installing local requirements --
ADD requirements.txt /deps/outer-all_agent/src/requirements.txt

# 使用清华 PyPI 镜像安装依赖
RUN PYTHONDONTWRITEBYTECODE=1 uv pip install --system --no-cache-dir -c /api/constraints.txt -r /deps/outer-all_agent/src/requirements.txt -i https://pypi.tuna.tsinghua.edu.cn/simple
# -- End of local requirements install --

# 预装 Excel MCP 到独立环境，运行时不依赖 uvx 联网下载
RUN uv venv /opt/excel-mcp --python /usr/local/bin/python3 && \
    uv pip install --python /opt/excel-mcp/bin/python --no-cache-dir \
        -i https://pypi.tuna.tsinghua.edu.cn/simple \
        excel-mcp-server==2.5.8
ENV EXCEL_MCP_SITE_PACKAGES=/opt/excel-mcp/lib/python3.11/site-packages

# -- Adding non-package dependency all_agent --
ADD . /deps/outer-all_agent/src
RUN set -ex && \
    for line in '[project]' \
                'name = "all_agent"' \
                'version = "0.1"' \
                '[tool.setuptools.package-data]' \
                '"*" = ["**/*"]' \
                '[build-system]' \
                'requires = ["setuptools>=61"]' \
                'build-backend = "setuptools.build_meta"'; do \
        echo "$line" >> /deps/outer-all_agent/pyproject.toml; \
    done
# -- End of non-package dependency all_agent --


# -- Installing all local dependencies --

RUN for dep in /deps/*; do             echo "Installing $dep";             if [ -d "$dep" ]; then                 echo "Installing $dep";                 (cd "$dep" && PYTHONDONTWRITEBYTECODE=1 uv pip install --system --no-cache-dir -c /api/constraints.txt -e . -i https://pypi.tuna.tsinghua.edu.cn/simple);             fi;         done

# -- End of local dependencies install --

ENV LANGSERVE_GRAPHS='{"agent": "/deps/outer-all_agent/src/main.py:agent"}'
# 确保无 __init__.py 的顶层目录（base/conn/utils）可被导入
ENV PYTHONPATH=""
ENV PYTHONPATH=/deps/outer-all_agent/src:${PYTHONPATH}

# -- Ensure user deps didn't inadvertently overwrite langgraph-api
RUN mkdir -p /api/langgraph_api /api/langgraph_runtime /api/langgraph_license && touch /api/langgraph_api/__init__.py /api/langgraph_runtime/__init__.py /api/langgraph_license/__init__.py
RUN PYTHONDONTWRITEBYTECODE=1 uv pip install --system --no-cache-dir --no-deps -e /api  -i https://pypi.tuna.tsinghua.edu.cn/simple
# -- End of ensuring user deps didn't inadvertently overwrite langgraph-api --
# -- Removing build deps from the final image ~<:==~~~
RUN pip uninstall -y pip setuptools wheel
RUN rm -rf /usr/local/lib/python*/site-packages/pip* /usr/local/lib/python*/site-packages/setuptools* /usr/local/lib/python*/site-packages/wheel* && find /usr/local/bin -name "pip*" -delete || true
RUN rm -rf /usr/lib/python*/site-packages/pip* /usr/lib/python*/site-packages/setuptools* /usr/lib/python*/site-packages/wheel* && find /usr/bin -name "pip*" -delete || true
# 保留 uv 工具，不卸载

WORKDIR /deps/outer-all_agent/src

# publish-gate

[English](README.md) · 简体中文 · [Deutsch](README.de.md)

我在自己电脑上放了很多小工具和实验。把它们放上 GitHub 很容易；放上去的时候不带家目录路径、电子邮件地址或写了一半的许可证行，才是我老是做错的部分。这个仓库就是我最后整理出来的检查清单，写成了给编程助手用的 skill，外加两个强制执行它的命令。

## 里面有什么

- `bin/publish-scan` 检查一个文件夹里有没有不该公开的东西，发现任何问题就以 1 退出。
- `bin/publish-repo` 把一个准备好的文件夹发布为新仓库。除非传入 `--yes`，否则它只是 dry run。
- `skill/SKILL.md` 是完整流程：盘点、仓库所有者对每个仓库给一个是/否、在副本上工作、独立审查、扫描、发布、报告。
- `templates/` 里有我交给第二个会话的审查说明、我在每个仓库旁边给自己写的私人笔记，以及一个 deny list 示例。

## 要求

扫描器需要 Python 3.9 或更新版本，不需要额外的包。发布需要 Bash、`git` 2.28 或更新版本，以及 GitHub CLI `gh`（已登录）。我在 macOS 上使用。Linux 应该也能用；我没试过。

## 安装

```
git clone https://github.com/yusongcao2004/publish-gate.git
cd publish-gate
export PATH="$PWD/bin:$PATH"
```

要把这个流程作为 skill 使用，把 `skill/SKILL.md` 复制到你的助手的 skills 文件夹里。

## 扫描

```
publish-scan path/to/folder
publish-scan path/to/folder --deny deny.txt --exclude NOTE.md
```

阻断性发现：常见格式的私钥、API key 和 token，JSON web token，赋值给 `password` 或 `api_key` 这类名字的带引号的密钥（明显是占位符的值会放行，比如包含 "example" 或 "fixture" 的值），电子邮件地址，家目录路径，commit 署名尾行（attribution trailer），许可证里遗留的占位符，deny list 上的任何内容，以及缺少 README。警告：IP 地址、大文件、符号链接、非 ASCII 文件名、缺少许可证。`--strict` 会让警告也变成阻断。

deny list 是一个纯文本文件，每行一个私密词，比如你的真实姓名、一个客户、一个域名。匹配不区分大小写，也会检查文件名。把这个文件放在所有仓库之外。`templates/deny.example.txt` 展示了格式。

二进制文件不会被跳过。扫描器会从中提取可打印文本，这样能发现留在音频或图片元数据里的地址。

`example.com` 的地址、服务商的 "noreply" 地址、`/Users/you/` 这样的家目录路径，以及保留给文档用的 IP 地址段都会被接受。报告里的密钥会被遮蔽。

退出状态：0 表示没有阻断项，1 表示有阻断性发现，2 表示用法错误。

## 发布

```
publish-repo path/to/folder --owner your-account --desc "One line" --keep-out NOTE.md
```

这会运行扫描，打印将被提交的文件，然后停下。不会创建任何东西。

```
export PUBLISH_GATE_NAME="your-account"
export PUBLISH_GATE_EMAIL="12345+your-account@users.noreply.github.com"
publish-repo path/to/folder --owner your-account --desc "One line" --keep-out NOTE.md --yes
```

加上 `--yes` 后，它会严格用这个身份在 `main` 上做第一次 commit（从不使用全局 git 身份），用 `gh` 创建仓库，并以 `gh` 当前登录的账号 push。用 `--keep-out` 指定的文件留在磁盘上，通过 `.git/info/exclude` 排除，所以它们的名字不会出现在发布出去的 `.gitignore` 里。除非传入 `--private`，仓库都是公开的。

如果创建仓库或 push 失败，比如主机提示你创建仓库太快，本地 commit 会保留。稍后加上 `--resume` 再运行同一条命令，它会从那个 commit 继续。

在以下情况它会拒绝运行：扫描有阻断项、文件夹里已经有 `.git`、仓库已经存在，或者 commit message 带有署名行。

## 测试

```
bash tests/run.sh
```

测试是离线的。它们在运行时构建 fixture，用一个替身代替 `gh`，并且只在临时目录里做 commit。

## 局限

扫描器基于模式匹配。它不会注意到用普通文字写出的私密事实、聊天截图或客户的 logo。这正是 deny list 和自己读一遍文件的用处。它只看文件夹里的文件，不看 git 历史，所以要在第一次 commit 之前使用。`publish-repo` 只做第一次 commit；它不是发版工具。

## 许可证

MIT。

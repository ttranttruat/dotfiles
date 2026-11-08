# Dotfiles

Repo private. README này là sổ tay cho chính mình trong tương lai: cách cài mọi
thứ trên máy mới, cách dùng hằng ngày, và cách mở rộng hoặc cấu hình lại mà không
phải nhớ lại vì sao mọi thứ được xây dựng như vậy. Tất cả được liên kết vào
`$HOME` bằng [GNU Stow](https://www.gnu.org/software/stow/).

> **Về ngôn ngữ:** văn bản giải thích viết bằng tiếng Việt. Lệnh, phím tắt, tên
> option, tên file và các đoạn code mẫu giữ nguyên tiếng Anh để sao chép dùng
> được ngay. Comment trong code của repo cũng viết bằng tiếng Anh (xem phần Quy ước).

## Mục lục

- [Bắt đầu nhanh](#bắt-đầu-nhanh)
- [Quản lý repo bằng Stow](#quản-lý-repo-bằng-stow)
- [Zsh](#zsh)
- [Starship](#starship)
- [Neovim](#neovim)
  - [Yêu cầu](#yêu-cầu)
  - [Cấu trúc thư mục và nơi đặt từng thứ](#cấu-trúc-thư-mục-và-nơi-đặt-từng-thứ)
  - [Sử dụng hằng ngày](#sử-dụng-hằng-ngày)
  - [Plugin và cập nhật](#plugin-và-cập-nhật)
  - [Mở rộng Neovim: các công thức](#mở-rộng-neovim-các-công-thức)
  - [Quy ước của Neovim](#quy-ước-của-neovim)
  - [Xử lý sự cố Neovim](#xử-lý-sự-cố-neovim)
  - [Các quyết định thiết kế](#các-quyết-định-thiết-kế)

---

## Bắt đầu nhanh

Các lệnh dưới đây dùng tên gói của Debian/Ubuntu; hãy đổi cho phù hợp nếu dùng
distro khác.

```sh
# 1. Công cụ
sudo <packaged manager> install git stow neovim zsh eza fzf zsh-autosuggestions zsh-syntax-highlighting
#    + starship (https://starship.rs), Neovim 0.12+, và một Nerd Font đặt làm font của terminal

# 2. Dotfiles
git clone <url-repo-này> ~/.dotfiles
cd ~/dotfiles
mkdir -p ~/.config                 # quan trọng, xem "Lưu ý khi dùng Stow"
stow -t ~ zsh starship nvim

# 3. Đặt zsh làm login shell, rồi đăng nhập lại
chsh -s "$(command -v zsh)"
```

Sau đó mở terminal mới (để có prompt và alias) và chạy `nvim` một lần (xem
[Lần chạy đầu tiên trên máy mới](#yêu-cầu)).

| Thành phần | Là gì | Chi tiết |
|------------|-------|----------|
| Zsh | History, alias, fzf, completion, autosuggestions, syntax highlighting | [Zsh](#zsh) |
| Starship | Prompt hai dòng: thư mục, nhánh git, trạng thái git; thời gian chạy lệnh ở bên phải | [Starship](#starship) |
| Neovim | Cấu hình ưu tiên tính năng có sẵn, dùng `vim.pack`, không cần trình quản lý plugin | [Neovim](#neovim) |

---

## Quản lý repo bằng Stow

Mỗi thư mục cấp cao nhất là một **gói stow**. Nội dung bên trong phản chiếu cấu
trúc của `$HOME`: file `zsh/.zshrc` trở thành symlink `~/.zshrc`.

```
dotfiles/
├── README.md                    nằm ngoài mọi gói: không bao giờ được link
├── zsh/
│   └── .zshrc                   -> ~/.zshrc
├── starship/
│   └── .config/
│       └── starship.toml        -> ~/.config/starship.toml
└── nvim/
    └── .config/
        └── nvim/                -> ~/.config/nvim  (symlink tới cả thư mục)
            ├── init.lua
            └── ...
```

| Việc cần làm | Lệnh (chạy ở thư mục gốc của repo) |
|--------------|------------------------------------|
| Link các gói | `stow -t ~ zsh starship nvim` |
| Chạy thử, chỉ in ra việc sẽ làm | `stow -nv -t ~ zsh` |
| Link lại sau khi di chuyển hoặc thêm file | `stow -R -t ~ nvim` |
| Gỡ link của một gói | `stow -D -t ~ nvim` |
| Thêm gói mới | tạo `<tên>/` phản chiếu `$HOME`, rồi `stow -t ~ <tên>` |

`-t ~` chỉ định thư mục đích một cách tường minh, nên lệnh chạy đúng dù repo được
clone ở đâu.

### Lưu ý khi dùng Stow

- **File thật đã tồn tại.** Stow từ chối ghi đè (ví dụ `~/.zshrc` do distro tạo).
  Hãy dời nó đi trước: `mv ~/.zshrc ~/.zshrc.bak`. Tránh dùng `--adopt`: tùy chọn
  này kéo file hiện có *vào repo*, ghi đè lên bản trong repo.
- **Tạo `~/.config` trước.** Nếu thư mục này chưa tồn tại, stow sẽ link cả thư mục
  vào repo, và mọi chương trình ghi vào `~/.config` sau đó sẽ ghi thẳng vào repo
  này. Với `mkdir -p ~/.config`, stow chỉ link `starship.toml` và `nvim`.
- **`~/.config/nvim` phải là symlink, không phải thư mục thật.** Kiểm tra bằng
  `ls -ld ~/.config/nvim` sau khi stow. Nhờ vậy các file sinh ra lúc chạy, nhất là
  `nvim-pack-lock.json`, nằm trong repo và commit được. Nếu `~/.config/nvim` đã tồn
  tại như một thư mục thật, stow sẽ link từng file riêng lẻ và lockfile bị tạo ra
  ngoài repo: hãy sao lưu thư mục đó, xóa nó, rồi chạy `stow -R -t ~ nvim`. Không
  dùng `--no-folding` cho `nvim`.
- File bạn thêm vào bên trong thư mục `nvim` (đã được link nguyên thư mục) xuất
  hiện ngay trong `~/.config/nvim`, không cần stow lại. Gói `zsh` chỉ là một
  symlink tới một file, nên sửa file cũng không cần làm gì thêm.

---

## Zsh

Một file duy nhất, `zsh/.zshrc`, chia thành các khối có nhãn theo thứ tự cố định.
Mọi công cụ tùy chọn đều được kiểm tra điều kiện (`command -v …` hoặc kiểm tra
file), nên file vẫn nạp bình thường trên máy thiếu một vài công cụ.

### Phụ thuộc

| Công cụ | Vai trò | Gói Debian/Ubuntu |
|---------|---------|-------------------|
| `eza` | Thay thế `ls` (icon cần Nerd Font) | `eza` |
| `fzf` | Tìm kiếm mờ (fuzzy): lịch sử, file, thư mục | `fzf` |
| `zsh-autosuggestions` | Gợi ý ngay trên dòng lệnh dựa vào lịch sử | `zsh-autosuggestions` |
| `zsh-syntax-highlighting` | Tô màu dòng lệnh khi đang gõ | `zsh-syntax-highlighting` |
| `starship` | Prompt, xem [Starship](#starship) | trình cài đặt trên starship.rs |

### Các khối theo thứ tự

| # | Khối | Tác dụng |
|---|------|----------|
| 1 | Chặn shell không tương tác | Thoát ngay nếu shell không phải shell tương tác |
| 2 | History | Xem bảng bên dưới |
| 3 | Path | Thêm `~/.local/bin` và `~/bin` vào đầu `PATH` |
| 4 | eza | Alias `ls`, `ll`, `la`, `lt`, chỉ khi có `eza` |
| 5 | Alias git | `gs`, `ga`, `gc`, `gcm`, `gp`, `gl` |
| 6 | fzf | Nạp key binding và completion từ `/usr/share/doc/fzf/examples/` |
| 7 | Completion | `compinit`, thêm thư mục vào `fpath`, kiểu khớp và kiểu menu |
| 8 | zsh-autosuggestions | Nạp từ đường dẫn đầu tiên tồn tại |
| 9 | zsh-syntax-highlighting | Nạp từ đường dẫn đầu tiên tồn tại |
| 10 | Starship | `eval "$(starship init zsh)"`, phải nằm cuối cùng |

**History** (`~/.zsh_history`): `HISTSIZE=10000`, `SAVEHIST=20000`.

| Option | Tác dụng |
|--------|----------|
| `APPEND_HISTORY` | Ghi nối vào file khi thoát thay vì ghi đè |
| `HIST_IGNORE_DUPS` | Không lưu lệnh giống hệt lệnh ngay trước đó |
| `HIST_IGNORE_SPACE` | Lệnh bắt đầu bằng dấu cách không được lưu (tiện khi gõ chuỗi bí mật) |
| `HIST_FIND_NO_DUPS` | Tìm trong lịch sử sẽ bỏ qua các mục trùng |
| `SHARE_HISTORY` | Mọi shell đang mở dùng chung một lịch sử, cập nhật tức thì |

### Alias

| Alias | Mở rộng thành |
|-------|---------------|
| `ls` | `eza --icons=auto` |
| `ll` | `eza -lah --icons=auto --git` |
| `la` | `eza -a --icons=auto --git` |
| `lt` | `eza --tree --level=2 --icons=auto --git` |
| `gs` | `git status` |
| `ga` | `git add` |
| `gc` | `git commit` |
| `gcm` | `git commit -m` |
| `gp` | `git push` |
| `gl` | `git log --graph --decorate --all` |

`gs` che mất lệnh `gs` của Ghostscript; khi cần dùng bản thật, chạy `command gs`.

### Phím tắt và hành vi

| Phím | Tác dụng | Nguồn |
|------|----------|-------|
| `Ctrl-R` | Tìm mờ trong lịch sử | fzf |
| `Ctrl-T` | Chọn một file bằng tìm mờ và dán đường dẫn vào dòng lệnh | fzf |
| `Alt-C` | Chọn một thư mục bằng tìm mờ rồi `cd` vào | fzf |
| `**` rồi `Tab` | Completion mờ (ví dụ `vim **<Tab>`) | fzf |
| `→` hoặc `End` | Chấp nhận gợi ý màu xám | zsh-autosuggestions |
| `Tab` | Menu completion, duyệt bằng phím mũi tên | `zstyle … menu select` |

Completion không phân biệt hoa thường (gõ chữ thường vẫn khớp chữ hoa) và menu
dùng màu từ `LS_COLORS`.

### Mở rộng Zsh

**Thêm alias.** Đặt vào đúng khối. Nếu alias phụ thuộc một công cụ, hãy kiểm tra
điều kiện giống khối eza:

```zsh
if command -v bat >/dev/null 2>&1; then
    alias cat="bat --paging=never"
fi
```

**Thêm plugin được phân phối dưới dạng gói của distro.** Sao chép mẫu của các khối
plugin hiện có (hai đường dẫn ứng viên: kiểu Debian/Ubuntu và kiểu Arch) và đặt
khối mới **phía trên** khối syntax-highlighting:

```zsh
# ==================================================
# <plugin-name>
# ==================================================

if [[ -f /usr/share/<plugin>/<plugin>.zsh ]]; then
    source /usr/share/<plugin>/<plugin>.zsh
elif [[ -f /usr/share/zsh/plugins/<plugin>/<plugin>.zsh ]]; then
    source /usr/share/zsh/plugins/<plugin>/<plugin>.zsh
fi
```

`zsh-syntax-highlighting` phải nằm sau mọi plugin và mọi keybinding khác, và dòng
Starship phải nằm sau nó: không được có gì khác đứng sau hai khối đó.

**Thêm completion cho một CLI.**

- Nếu công cụ đi kèm file completion `_tên`, đặt thư mục chứa nó vào `fpath`
  **trước** `compinit`, trong khối Completion: `fpath=(~/.zsh/completions $fpath)`.
- Nếu công cụ tự in ra script completion (`tool completion zsh`), hãy source nó
  **sau** `compinit`: `source <(tool completion zsh)`.

**Thêm một mục vào PATH.** Sửa khối Path. Xem phần *Các điểm lưu ý đã biết* về nơi
`PATH` thực sự nên nằm.

**Cấu hình riêng cho từng máy** (mẫu tùy chọn, hiện chưa có trong file): cuối
file, trước khối Starship, thêm dòng
`[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local` và không đưa file đó vào repo.

**Kiểm thử thay đổi.**

```sh
zsh -n ~/.zshrc               # kiểm tra cú pháp, không chạy gì
exec zsh                      # nạp lại ngay trong shell hiện tại
time zsh -i -c exit           # đo thời gian khởi động
```

Nếu có gì hỏng, comment bớt một nửa số khối, nạp lại, rồi lặp lại cho đến khi
tìm ra khối gây lỗi.

### Quy ước của .zshrc

- Mỗi khối lo một việc, mở đầu bằng banner `# ====` dài 50 ký tự với tiêu đề nằm
  giữa hai dòng kẻ; cách nhau hai dòng trống.
- Thụt lề 4 dấu cách bên trong khối `if`.
- Thứ tự: chặn shell không tương tác, history, path, alias, công cụ, completion,
  plugin, prompt.
- Công cụ tùy chọn nào cũng phải kiểm tra điều kiện, để thiếu công cụ thì khối đó
  âm thầm không làm gì.

### Các điểm lưu ý đã biết

- **Kích thước history.** `SAVEHIST` (20000) lớn hơn `HISTSIZE` (10000), nhưng shell
  chỉ giữ `HISTSIZE` mục trong bộ nhớ, nên các mục cũ hơn không tìm kiếm được. Đặt
  `HISTSIZE` bằng hoặc lớn hơn `SAVEHIST` nếu muốn dùng đủ 20000.
- **`PATH` đặt trong `.zshrc`**, nên chỉ zsh tương tác mới thấy `~/.local/bin`. Chương
  trình khởi chạy từ launcher, cron hoặc script không tương tác sẽ không thấy. Nếu
  điều này quan trọng, chuyển dòng `export PATH=…` sang `~/.zshenv` (một file mới
  `zsh/.zshenv` trong gói zsh).
- **Đường dẫn fzf chỉ đúng với Debian/Ubuntu.** Trên distro khác, key binding sẽ
  không được nạp mà không có cảnh báo nào. Với fzf 0.48 trở lên, dùng
  `source <(fzf --zsh)` chạy được ở mọi nơi.
- **`gs`** che mất Ghostscript (xem phần Alias).

### Sự cố thường gặp với Zsh

| Triệu chứng | Nguyên nhân có thể và cách sửa |
|-------------|--------------------------------|
| Không có gợi ý hoặc không tô màu | Chưa cài gói plugin, hoặc plugin nằm ở đường dẫn mà file không kiểm tra. Chạy `ls /usr/share/zsh*` rồi thêm đường dẫn đó |
| `Ctrl-R` / `Ctrl-T` / `Alt-C` không làm gì | File key binding của fzf không nằm ở `/usr/share/doc/fzf/examples/`; xem Các điểm lưu ý đã biết |
| Icon hiện thành ô vuông | Font của terminal không phải Nerd Font |
| Thiếu completion cho một công cụ mới | Completion chưa nằm trong `fpath` trước `compinit`, hoặc `~/.zcompdump` đã cũ: `rm ~/.zcompdump*; exec zsh` |
| Shell khởi động chậm | `time zsh -i -c exit`; tắt dần từng khối để tìm khối chậm, dùng `starship timings` cho prompt |

---

## Starship

Một file duy nhất, `starship/.config/starship.toml`, được link tới
`~/.config/starship.toml`. Nó được kích hoạt bởi dòng cuối của `.zshrc`. Thay đổi
có hiệu lực ở prompt kế tiếp, không cần nạp lại.

**Cần một Nerd Font** trong terminal: ký tự prompt dùng glyph của Nerd Font (và
`eza --icons` cũng vậy).

### Prompt hiển thị gì

```
<dòng trống>
~/dotfiles main [ +1 !2 ?3 ⇡1 ]
<biểu tượng>                                               ◄ 2s
```

| Phần | Vị trí | Kiểu |
|------|--------|------|
| Thư mục (chỉ đường dẫn) | dòng 1 | cyan đậm |
| Nhánh git (chỉ tên nhánh) | dòng 1 | tím đậm |
| Trạng thái git | dòng 1, ẩn khi cây làm việc sạch | ngoặc tím đậm, số đếm có màu riêng |
| Ký tự prompt | dòng 2 | biểu tượng: xanh lá khi thành công, đỏ sau khi có lỗi |
| Thời gian chạy lệnh | mép phải của dòng 2 | trắng sáng, chỉ hiện với lệnh chạy từ 500 ms trở lên |

Phần bên phải là right prompt của zsh, luôn nằm cùng dòng với nơi bạn gõ lệnh.
`add_newline = true` in một dòng trống trước mỗi prompt.

**Ký hiệu trạng thái git**

| Ký hiệu | Ý nghĩa | Màu |
|---------|---------|-----|
| `+N` | đã stage | xanh lá sáng |
| `!N` | đã sửa | vàng sáng |
| `»N` | đã đổi tên | xanh dương sáng |
| `-N` | đã xóa | đỏ |
| `?N` | chưa được theo dõi (untracked) | đỏ sáng |
| `≡N` | đã stash | tím |
| `≠N` | xung đột | đỏ đậm |
| `⇡N` | đi trước remote | xanh lá sáng |
| `⇣N` | tụt sau remote | đỏ sáng |
| `⇕⇡N⇣M` | phân kỳ (vừa đi trước vừa tụt sau) | tím sáng |

Màu là tên màu ANSI, nên đi theo bảng màu của terminal.

### Cấu trúc file

- `"$schema"` bật tính năng kiểm tra và gợi ý trong trình soạn thảo.
- `format` là chuỗi nhiều dòng. Dòng kết thúc bằng `\` được nối với dòng kế tiếp,
  nên hàng đầu tiên là `$directory$git_branch$git_status`, còn `$character` nằm
  trên hàng riêng.
- `right_format` chứa những gì hiển thị ở bên phải (`$cmd_duration`).
- Mỗi module đều có `format` và `style` riêng, nên prompt không chứa số phiên bản
  hay icon nào ngoài ký tự prompt.

### Mở rộng Starship

**Thêm một module vào prompt.** Đưa `$module` vào `format` và tạo bảng cấu hình
cho nó. Mọi dòng của hàng đầu tiên, trừ dòng cuối, đều kết thúc bằng `\`; vì vậy
khi thêm module sau `$git_status`, phải thêm `\` vào dòng `$git_status`:

```toml
format = """
$directory\
$git_branch\
$git_status\
$python
$character
"""

[python]
style = "bold yellow"
format = "[$virtualenv]($style) "
```

Làm theo các module hiện có: đặt cả `style` lẫn `format`, và kết thúc `format`
bằng một dấu cách.

**Chuyển một module sang bên phải.** Đưa `$module` vào `right_format` thay vì `format`.

**Ẩn một module.** Trong bảng `[module]` đặt `disabled = true`.

**Đổi ngưỡng hiển thị thời gian chạy lệnh.** Sửa `min_time` trong `[cmd_duration]`,
đơn vị là mili giây.

**Đổi ký tự prompt.** Sửa `success_symbol`, `error_symbol` và `vimcmd_symbol`
trong `[character]`. `vimcmd_symbol` chỉ dùng khi zsh chạy ở chế độ vi
(`bindkey -v`), mà `.zshrc` này không bật, nên hiện tại nó không bao giờ hiện.

**Kiểm tra và gỡ lỗi.**

```sh
starship explain              # từng phần của prompt hiện tại là gì
starship timings              # mỗi module mất bao lâu
starship module git_status    # hiển thị riêng một module
starship print-config         # cấu hình đã điền đủ giá trị mặc định
```

### Sự cố thường gặp với Starship

| Triệu chứng | Nguyên nhân có thể và cách sửa |
|-------------|--------------------------------|
| Ký tự prompt là ô vuông hoặc bị mất | Font của terminal không phải Nerd Font |
| Prompt chỉ là `%` hoặc `$` thông thường | `starship` chưa được cài hoặc không nằm trong `PATH`; chạy `command -v starship` |
| Prompt chậm trong repo lớn | `starship timings`; thường `git_status` là thủ phạm. Đặt `disabled = true` trong `[git_status]` hoặc tinh chỉnh nó |
| Thay đổi không được áp dụng | Kiểm tra `~/.config/starship.toml` có đúng là symlink vào repo không (`ls -l`), hoặc biến `STARSHIP_CONFIG` có trỏ sang chỗ khác không |
| Lỗi cấu hình | Starship in cảnh báo ngay trên prompt; kiểm tra file với `$schema` trong trình soạn thảo |

---

## Neovim

Yêu cầu **Neovim 0.12+**. Mọi thứ được xây dựng trên tính năng có sẵn
(`vim.pack`, `vim.hl`, `vim.lsp.config`, `vim.lsp.enable`); không có trình quản
lý plugin nào cần học. Thư mục gốc của config là `nvim/.config/nvim/` trong repo,
được stow link tới `~/.config/nvim` (xem [Lưu ý khi dùng Stow](#lưu-ý-khi-dùng-stow)).

### Yêu cầu

| Công cụ | Dùng bởi |
|---------|----------|
| `git` | `vim.pack`, gitsigns |
| `tree-sitter` CLI, trình biên dịch C, `tar`, `curl` | các parser của treesitter (được biên dịch ngay trên máy) |
| `clangd`, `lua-language-server` | Mason tự cài |
| `stylua`, `clang-format` | `config/format.lua`; không được cài tự động: dùng `:Mason` (các gói `stylua`, `clang-format`) hoặc trình quản lý gói của hệ thống |
| clipboard provider (wl-clipboard, xclip, xsel, ...) | `clipboard = unnamedplus` |
| `compile_commands.json` ở thư mục gốc dự án | clangd (CMake: `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`, hoặc tạo bằng `bear`) |
| `~/.clang-format` với `UseTab: Always`, `IndentWidth: 4`, `TabWidth: 4` | các dự án C/C++ không có `.clang-format` riêng (style dự phòng là LLVM = 2 dấu cách) |

**Lần chạy đầu tiên trên máy mới**

1. Cài các công cụ ở trên và chạy `stow -t ~ nvim`.
2. Chạy `nvim`. `vim.pack` clone các plugin (có thể hỏi xác nhận), Mason bắt đầu
   cài `lua_ls` và `clangd`, treesitter biên dịch các parser. Chờ khoảng một phút;
   theo dõi qua `:Mason` và `:messages`.
3. Thoát và mở lại `nvim`. Mở một file `.lua` và một file `.c`, kiểm tra tô màu
   cú pháp, diagnostics và completion có hoạt động.
4. Chạy `:checkhealth` và xử lý những gì nó báo là thiếu.

### Cấu trúc thư mục và nơi đặt từng thứ

Thư mục gốc như nó nằm trên đĩa, `~/.config/nvim/`:

```
~/.config/nvim/
├── init.lua                   điểm vào: chỉ nạp các module, theo thứ tự
├── nvim-pack-lock.json        do vim.pack tạo ở lần chạy đầu; nhớ commit
├── lsp/                       cấu hình từng server (Neovim tự nạp)
│   ├── lua_ls.lua
│   └── clangd.lua
└── lua/
    ├── config/                lõi: không cần plugin; file chạy khi được require
    │   ├── options.lua        các option của editor, phím leader (nạp đầu tiên)
    │   ├── keymaps.lua        phím tắt toàn cục
    │   ├── autocmds.lua       làm sáng chữ vừa yank, tự :nohlsearch
    │   ├── diagnostics.lua    cách hiển thị diagnostics và phím tắt của nó
    │   ├── format.lua         <leader>f và format khi lưu
    │   └── pack.lua           hook build của vim.pack và các lệnh :Pack*
    ├── plugins/               mỗi plugin một file: vim.pack.add + setup + phím tắt
    │   ├── colorscheme.lua    everforest
    │   ├── treesitter.lua     tô màu cú pháp và thụt lề
    │   ├── lsp.lua            mason, vim.lsp.enable, phím tắt LSP
    │   ├── cmp.lua            blink.cmp, capabilities của LSP (tắt snippet)
    │   ├── autopairs.lua      nvim-autopairs: tự đóng ngoặc và nháy
    │   ├── explorer.lua       oil.nvim
    │   └── git.lua            gitsigns.nvim
    └── ui/                    module tự viết, không phụ thuộc, cung cấp setup()
        ├── bufferline.lua
        └── statusline.lua
```

**Muốn thay đổi thì sửa ở đâu?**

| Tôi muốn... | Sửa |
|-------------|-----|
| đổi một option của editor | `lua/config/options.lua` |
| thêm phím tắt toàn cục (không liên quan plugin) | `lua/config/keymaps.lua` |
| thêm phím tắt cho một plugin | file của plugin đó trong `lua/plugins/` |
| thêm phím tắt cần có LSP server | callback `LspAttach` trong `lua/plugins/lsp.lua` |
| thêm autocmd (không liên quan plugin) | `lua/config/autocmds.lua` |
| đổi cách diagnostics hiển thị hoặc nhảy | `lua/config/diagnostics.lua` |
| đổi cách format | `lua/config/format.lua` |
| đổi cấu hình của một language server | `lsp/<server>.lua` |
| cài hoặc bật một language server | danh sách `servers` trong `lua/plugins/lsp.lua` |
| thêm hoặc bớt một treesitter parser | danh sách `install({...})` trong `lua/plugins/treesitter.lua` |
| đổi colorscheme | `lua/plugins/colorscheme.lua` |
| chỉnh statusline hoặc bufferline | lời gọi `setup({...})` trong `init.lua`, hoặc module trong `lua/ui/` |
| thêm một plugin | file mới trong `lua/plugins/` + một dòng `require` trong `init.lua` |

**Thứ tự nạp** được định nghĩa trong `init.lua` và quan trọng ở bốn chỗ:
`config.options` đầu tiên (phím leader phải có trước mọi phím tắt),
`config.pack` trước mọi lời gọi `vim.pack.add`, `plugins.colorscheme` trước mọi
thứ đọc highlight group, và `ui.*` sau cùng (chúng lấy màu từ các highlight).

### Sử dụng hằng ngày

#### Phím tắt chung

Phím leader là `<Space>`. Cột chế độ: `n` = Normal, `x` = Visual, `i` = Insert.

| Phím | Chế độ | Tác dụng | Định nghĩa tại |
|------|--------|----------|----------------|
| `<leader>w` / `<leader>q` | n | Ghi buffer / đóng cửa sổ | config/keymaps |
| `<leader>bd` | n | Đóng buffer, giữ nguyên cửa sổ (từ chối buffer chưa lưu) | config/keymaps |
| `<` / `>` | x | Dịch lề vùng chọn và giữ vùng chọn | config/keymaps |
| `<C-j>` / `<C-k>` | x | Chuyển các dòng đang chọn xuống / lên (tự thụt lề lại nếu có cách thụt lề) | config/keymaps |
| `<leader>e` | n | Oil, cửa sổ nổi | plugins/explorer |
| `\\` | n | Oil, thư mục hiện tại (hai dấu gạch chéo ngược) | plugins/explorer |
| `gd` / `gD` / `gy` | n | Đi tới định nghĩa / khai báo / định nghĩa kiểu | plugins/lsp |
| `<leader>h` | n | Chuyển giữa file nguồn và header (chỉ clangd) | plugins/lsp |
| `<leader>d` | n | Diagnostics của dòng hiện tại | config/diagnostics |
| `[d` / `]d` | n | Diagnostic trước / sau | config/diagnostics |
| `<leader>f` | n | Format buffer | config/format |
| `]c` / `[c` | n | Hunk git kế tiếp / trước đó | plugins/git |
| `<leader>gs` / `<leader>gr` | n, x | Stage hoặc unstage / reset hunk (hoặc các dòng đang chọn) | plugins/git |
| `<leader>gp` | n | Xem trước hunk | plugins/git |
| `<leader>gb` / `<leader>gB` | n | Blame dòng hiện tại / bật tắt blame nội tuyến | plugins/git |

Các phím mặc định của Neovim cố ý **không** map lại: `]b` / `[b` buffer kế tiếp /
trước đó, `K` hover, `grn` đổi tên, `gra` code action, `grr` tham chiếu, `gri`
implementation, `grt` định nghĩa kiểu, `gO` danh sách symbol của tài liệu,
`<C-s>` signature help (chế độ Insert).

#### Completion (chế độ Insert, blink.cmp)

Snippet được tắt có chủ ý. Không có mục nào được chọn sẵn, nên `<CR>` chỉ xuống
dòng bình thường trừ khi bạn đã chọn một mục.

| Phím | Tác dụng |
|------|----------|
| `<C-space>` | Mở menu; khi menu đã mở thì bật tắt tài liệu |
| `<Tab>` / `<S-Tab>`, `<C-n>` / `<C-p>`, `<Down>` / `<Up>` | Mục kế tiếp / trước đó |
| `<CR>` | Chấp nhận mục đang chọn (xuống dòng thường nếu chưa chọn mục nào) |
| `<C-y>` | Chọn mục đầu tiên nếu chưa chọn, rồi chấp nhận |
| `<C-e>` | Đóng menu |
| `<C-b>` / `<C-f>` | Cuộn tài liệu |
| `<C-k>` | Bật tắt signature help |

#### Tự đóng ngoặc (chế độ Insert, nvim-autopairs)

Gõ dấu mở ngoặc hoặc dấu nháy sẽ tự chèn dấu đóng tương ứng; gõ dấu đóng sẽ bước
qua nó. `<CR>` giữa một cặp đưa dấu đóng xuống dòng riêng, và `<BS>` trên dấu mở
xóa cả hai. Việc đóng cặp được quyết định dựa trên cây cú pháp treesitter
(`check_ts`), và không thêm cặp nào bên trong chuỗi Lua. Plugin bị tắt trong buffer oil.

#### Oil (trình quản lý file)

Một thư mục là một buffer: đổi tên một dòng để đổi tên file, xóa một dòng để xóa
file, thêm một dòng để tạo file, rồi `:w` để áp dụng. `nvim .` mở oil.

Phím riêng của buffer oil: `<CR>` mở, `gv` chia dọc, `gh` chia ngang, `gt` tab
mới, `gp` xem trước, `gc` đóng, `gr` làm mới, `<BS>` lên thư mục cha, `g.` bật tắt
file ẩn, `g?` trợ giúp. Các phím này che `gt`, `gc` và `gv` toàn cục, chỉ bên trong
buffer oil.

#### Format

`<leader>f` format buffer; thao tác tương tự chạy khi lưu các file `*.lua`, `*.c`,
`*.h`, `*.cpp`, `*.hpp`, `*.cc`. Lua dùng `stylua`, C/C++ dùng `clang-format`. Nếu
thiếu công cụ, một cảnh báo hiện ra một lần và format của LSP được dùng thay thế
(có thể cho ra style khác).

#### Các hành vi khác đáng biết

- Đoạn văn bản vừa yank được làm sáng trong chốc lát.
- Highlight tìm kiếm biến mất ở phím không liên quan kế tiếp ở chế độ Normal, và
  tự hiện lại ở lần tìm kiếm kế tiếp (`n`, `N`, `/`, `*`, ...).
- Bufferline tự ẩn khi chỉ có một buffer và một tabpage; các tab bấm chuột được
  (chuột trái = chuyển tab, chuột giữa = đóng).
- Mọi thao tác xóa (`x`, `dd`, ...) cũng ghi đè clipboard hệ thống.

### Plugin và cập nhật

| Lệnh | Tác dụng |
|------|----------|
| `:PackUpdate [plugin ...]` | Cập nhật tất cả hoặc các plugin được nêu tên. Mở buffer xem lại thay đổi: `:write` để áp dụng, `:quit` để hủy (`!` bỏ qua bước xem lại) |
| `:PackRestore` | Đưa plugin về đúng phiên bản ghi trong lockfile (`!` bỏ qua bước xem lại) |
| `:PackList` | Liệt kê các plugin đang quản lý (● đã nạp, ○ chỉ mới cài) |
| `:PackClean` | Xóa các plugin còn trên đĩa nhưng không còn trong config (có hỏi xác nhận) |

Vị trí các thứ: plugin nằm ở `stdpath("data")/site/pack/core/opt`; lockfile là
`nvim-pack-lock.json` ở thư mục gốc config, tức
`nvim/.config/nvim/nvim-pack-lock.json` trong repo.

**Quy trình thường dùng**

- *Cập nhật:* `:PackUpdate`, đọc phần xem lại, `:write`, khởi động lại, kiểm tra
  mọi thứ còn chạy tốt, rồi commit `nvim-pack-lock.json` đã thay đổi.
- *Máy mới / vừa pull một lockfile mới hơn:* khi cài, plugin dùng đúng phiên bản
  trong lockfile; sau này nếu `git pull` làm lockfile thay đổi thì chạy `:PackRestore`.
- *Một bản cập nhật làm hỏng thứ gì đó:* trong repo chạy
  `git checkout nvim/.config/nvim/nvim-pack-lock.json`, rồi `:PackRestore`.
- *Gỡ một plugin:* xóa file của nó trong `lua/plugins/`, xóa dòng `require` của nó
  trong `init.lua`, khởi động lại, rồi chạy `:PackClean` trong một phiên mới.

**Ghim phiên bản:** blink.cmp theo các tag phát hành (`1.*`, nhờ vậy có sẵn bộ
so khớp đã biên dịch); nvim-treesitter theo nhánh `main` (bản viết lại).

### Mở rộng Neovim: các công thức

#### Thêm một plugin

1. Tạo `lua/plugins/<role>.lua`, đặt tên theo việc nó làm (không đặt theo tên plugin):

   ```lua
   --- lua/plugins/<role>.lua
   ---
   --- One line: what it does and why it is here.
   ---
   --- Load order: any.

   vim.pack.add({ "https://github.com/<owner>/<repo>" })

   require("<module>").setup({
   	-- only values that differ from the plugin defaults
   })
   ```

2. Thêm `require("plugins.<role>")` vào khối **Plugins** của `init.lua`.
3. Khởi động lại, chấp nhận việc cài đặt, rồi commit `nvim-pack-lock.json`.

Ghim phiên bản: dùng spec dạng bảng, `{ src = "https://github.com/<owner>/<repo>", version = "main" }`
cho một nhánh hoặc tag, hoặc `version = vim.version.range("1.*")` cho một khoảng phiên bản.

Phím tắt của plugin đặt trong cùng file, bên dưới phần setup, mỗi phím đều có `desc`.

#### Thêm một plugin cần bước build

Đăng ký hook **trước** `vim.pack.add`. Việc `require` `config.pack` ở đó đảm bảo
hook đã tồn tại khi lần cài đặt đầu tiên diễn ra:

```lua
local pack = require("config.pack")
pack.hooks["<plugin-name>"] = function()
	vim.cmd("SomeBuildCommand") -- runs after install and after every update
end

vim.pack.add({ "https://github.com/<owner>/<plugin-name>" })
```

Khóa của `hooks` là tên plugin như `:PackList` hiển thị (tên repository). Nếu cần
chạy lệnh bên ngoài, dùng `vim.system({ "make" }, { cwd = ev.data.path }):wait()`
bên trong hook; hook nhận sự kiện `PackChanged` qua tham số `ev`.

#### Thêm một language server

1. Thêm tên của nó vào `servers` trong `lua/plugins/lsp.lua`. Dùng tên theo
   nvim-lspconfig (`pyright`, `rust_analyzer`, `ts_ls`, ...). Chính danh sách này
   vừa cài nó qua Mason vừa bật nó:

   ```lua
   local servers = { "lua_ls", "clangd", "pyright" }
   ```

2. Chỉ khi cần cấu hình riêng mới tạo `lsp/<name>.lua`. File này được gộp lên trên
   định nghĩa gốc của nvim-lspconfig, nên chỉ liệt kê những gì khác biệt:

   ```lua
   --- lsp/pyright.lua
   ---@type vim.lsp.Config
   return {
   	settings = { python = { analysis = { typeCheckingMode = "basic" } } },
   }
   ```

3. Thêm treesitter parser của ngôn ngữ đó (bên dưới) và, nếu muốn, một formatter (bên dưới).

Snippet đã bị tắt cho mọi server thông qua `vim.lsp.config("*")` trong
`plugins/cmp.lua`, nên không cần làm gì thêm ở đó.

Với phím tắt riêng của một server, thêm nhánh `client.name == "<server>"` bên
trong callback `LspAttach` ở `plugins/lsp.lua`, giống cách phím chuyển nguồn/header
của clangd.

#### Thêm một formatter

Hai chỗ cần sửa trong `lua/config/format.lua`:

```lua
local formatters = {
	-- ...existing entries...
	python = function(file)
		return { "ruff", "format", "--stdin-filename", file, "-" }
	end,
}
```

Lệnh phải đọc buffer từ stdin và ghi kết quả ra stdout. Sau đó thêm mẫu tên file
(ví dụ `"*.py"`) vào danh sách `pattern` của autocmd `BufWritePre` ở cuối file,
nếu không formatter chỉ chạy khi bấm `<leader>f`.

Cài công cụ bằng `:Mason` hoặc trình quản lý gói của hệ thống. Một file
`stylua.toml` đặt ở thư mục gốc config, cạnh `init.lua`, sẽ cố định style Lua:
stylua tìm nó bằng cách duyệt các thư mục cha của file đang format
(`--search-parent-directories`).

#### Thêm một treesitter parser

Thêm ngôn ngữ vào danh sách `install({...})` trong `lua/plugins/treesitter.lua`.
Tô màu cú pháp và thụt lề tự bật cho mọi filetype có parser. Một số parser đi
theo cặp (markdown cần cả `markdown_inline`).

#### Thêm một phím tắt

1. Chọn file theo bảng ở [Cấu trúc thư mục và nơi đặt từng thứ](#cấu-trúc-thư-mục-và-nơi-đặt-từng-thứ).
2. Luôn đặt `desc` cho phím.
3. Xem bảng tiền tố bên dưới trước khi chọn phím.

| Tiền tố | Thuộc về | Quy tắc |
|---------|----------|---------|
| `<leader>w`, `<leader>q` | file, cửa sổ | phím đơn |
| `<leader>b` | buffer | hiện có `<leader>bd`; còn chỗ cho thêm `<leader>b*` |
| `<leader>g` | git | `<leader>g*` |
| `<leader>e` | explorer | phím đơn |
| `<leader>d` | diagnostics | phím đơn: **không** thêm `<leader>d*` |
| `<leader>f` | format | phím đơn: **không** thêm `<leader>f*` (một file picker sau này cần tiền tố khác) |
| `<leader>h` | chuyển nguồn/header của clangd | phím đơn: **không** thêm `<leader>h*` |
| `gd`, `gD`, `gy` | điều hướng LSP | chỉ có trong buffer, đặt khi LSP gắn vào |
| `gr*`, `gc*` | mặc định của Neovim (LSP, comment) | tránh map riêng ở đây |

Một phím mà đồng thời là phần đầu của một phím dài hơn sẽ khiến Neovim chờ
`timeoutlen` trước khi hành động. Đó là lý do các phím đơn không được có phím con.

#### Thêm một autocmd

Đặt trong `lua/config/autocmds.lua` (hoặc trong file plugin mà nó thuộc về), luôn
kèm `desc` và một augroup tên `user_<việc>` được tạo với `clear = true`:

```lua
vim.api.nvim_create_autocmd("BufWritePre", {
	group = vim.api.nvim_create_augroup("user_trim_whitespace", { clear = true }),
	desc = "Trim trailing whitespace on save",
	callback = function() --[[ ... ]] end,
})
```

`clear = true` nghĩa là nạp lại file không bao giờ tạo autocmd trùng lặp.

#### Thêm một option của editor

Thêm vào đúng section trong `lua/config/options.lua` (hoặc một section mới với
cùng kiểu đường kẻ phân cách), kèm comment ở cuối mỗi dòng. Nếu giá trị đã là mặc
định của Neovim, ghi rõ điều đó trong comment.

#### Đổi colorscheme

Sửa `lua/plugins/colorscheme.lua`. Đặt các biến của plugin **trước**
`vim.cmd.colorscheme(...)`. Statusline và bufferline lấy màu từ các highlight
group của colorscheme đang dùng và áp dụng lại ở mỗi lần `:colorscheme`, nên không
cần đổi gì thêm. Chỉ truyền `preset = "everforest"` cho `ui.statusline` khi muốn
cố định các mã màu hex everforest có sẵn.

#### Tinh chỉnh statusline hoặc bufferline

Cả hai là module độc lập trong `lua/ui/`, được cấu hình từ `init.lua`:

```lua
require("ui.bufferline").setup({
	hide_when_single = true, -- hide the tabline with one buffer and one tabpage
	modified_icon = "●",
	close_icon = "✕",
})

require("ui.statusline").setup({
	preset = "everforest",   -- or nil to derive colours from highlight groups
	globalstatus = true,     -- one statusline for all windows
	mode_colors = { Normal = "#a7c080", Insert = "String" }, -- hex or highlight group
	symbols = { modified = "[+]", readonly = "[RO]" },
})
```

Comment đầu mỗi module liệt kê mọi option và các highlight group nó định nghĩa
(`BufLine*`, `Stl*`). API công khai của bufferline: `require("ui.bufferline").close(bufnr?)`
và `.switch(bufnr)`. Module UI không định nghĩa phím tắt toàn cục; hãy gắn phím
trong `config/keymaps.lua`.

#### Thêm một module UI mới

Tạo `lua/ui/<name>.lua` trả về một bảng có hàm `setup()`, không phụ thuộc plugin
nào, bọc các hàm render trong `pcall`, và gọi `setup()` của nó từ khối
**User interface** trong `init.lua`.

### Quy ước của Neovim

- Thụt lề bằng tab thật (4 cột), chuỗi dùng nháy kép, và comment trong code viết
  bằng tiếng Anh (README này là ngoại lệ vì viết bằng tiếng Việt).
- Mỗi file mở đầu bằng header `---`: đường dẫn của nó tính từ thư mục gốc config
  (`lua/plugins/cmp.lua`), việc nó làm, các yêu cầu, và ghi chú về thứ tự nạp.
- Các section được ngăn bằng đường kẻ `-- ───…` như trong `options.lua`; mỗi dòng
  option đều có comment ở cuối.
- Khi setup plugin, chỉ viết **những giá trị khác mặc định của plugin**. Khi giữ
  lại một giá trị mặc định cho mục đích làm tài liệu, đánh dấu `(default)`.
- Mỗi phím tắt và autocmd đều có `desc`; mỗi augroup là `user_*` (config và plugin)
  hoặc `ui_*` (module ui) với `clear = true`.
- File plugin đặt tên theo vai trò (`explorer.lua`, không phải `oil.lua`), nên đổi
  plugin không phải đổi tên file.
- Cấu hình server nằm trong `lsp/`, không đặt trong các lời gọi `vim.lsp.config(...)`.

### Xử lý sự cố Neovim

Bắt đầu với `:checkhealth`, `:messages`, `:Mason` và `:PackList`.

| Triệu chứng | Nguyên nhân có thể và cách sửa |
|-------------|--------------------------------|
| Lỗi nêu tên một module lúc khởi động | Module đó nạp thất bại. Comment dòng `require` của nó trong `init.lua` để khoanh vùng |
| `nvim-pack-lock.json` không xuất hiện trong `git status` | `~/.config/nvim` không phải symlink tới repo; xem [Lưu ý khi dùng Stow](#lưu-ý-khi-dùng-stow) |
| Không có tô màu cú pháp ngay sau lần cài đầu tiên | Các parser vẫn đang biên dịch. Chờ rồi mở lại file. Kiểm tra `tree-sitter` CLI và trình biên dịch C (`:checkhealth nvim-treesitter`) |
| `cmd not executable` cho lua_ls hoặc clangd ở lần chạy đầu | Mason vẫn đang cài. Mở lại file khi `:Mason` cho thấy chúng đã cài xong |
| Language server không khởi động ở các lần sau | `:checkhealth vim.lsp`; kiểm tra tên đã có trong `servers` và Mason đã cài nó |
| clangd không tìm thấy header | Thiếu `compile_commands.json` ở thư mục gốc dự án |
| C/C++ được lưu với 2 dấu cách | Không tìm thấy `.clang-format` nên style dự phòng LLVM được dùng. Thêm `~/.clang-format` (xem phần Yêu cầu) |
| "stylua not found, falling back to LSP formatting" | Cài `stylua`; trong lúc chưa cài, Lua được lua_ls format theo một style khác |
| Menu completion không bao giờ hiện | blink.cmp cần một tag phát hành để tải bộ so khớp đã biên dịch; kiểm tra `:checkhealth blink.cmp` và kết nối mạng |
| `<CR>` không còn mở rộng giữa một cặp, hoặc không còn chấp nhận mục completion | nvim-autopairs và blink.cmp cùng map `<CR>` ở chế độ Insert. `:verbose imap <CR>` cho biết mapping nào đang thắng. Cách tạm: đặt `map_cr = false` trong `plugins/autopairs.lua` (mất việc xuống dòng giữa cặp ngoặc) |
| Yank hoặc paste không đi vào clipboard hệ thống | Chưa cài clipboard provider: `:checkhealth provider` |
| Một bản cập nhật làm hỏng plugin | Trong repo: `git checkout nvim/.config/nvim/nvim-pack-lock.json`, rồi `:PackRestore` |
| Một phím phải chờ rồi mới hoạt động | Có mapping khác bắt đầu bằng cùng các phím đó; xem bảng tiền tố ở trên |

### Các quyết định thiết kế

Ghi lại ở đây để không vô tình "sửa" nhầm.

- **Không dùng snippet ở bất cứ đâu.** Không có nguồn snippets, các mục Snippet bị
  lọc bỏ, và `snippetSupport` tắt, nên server chỉ gửi văn bản thường.
- **Tab thật, 4 cột; `smartindent` giữ tắt.** Nó kéo các dòng bắt đầu bằng `#` về
  cột 0 ở những filetype không có script thụt lề. Thụt lề theo filetype và theo
  treesitter thay thế nó.
- **`signcolumn = "yes:2"`.** Sign của diagnostic có độ ưu tiên cao hơn sign của
  git, nên với một cột duy nhất, sign git sẽ bị che ở mọi dòng có diagnostic.
- **Server được bật tường minh** (`automatic_enable = false`); danh sách `servers`
  là nguồn sự thật duy nhất cho cả việc cài và việc bật.
- **Cấu hình từng server nằm trong `lsp/`**, được gộp lên trên nvim-lspconfig, nên
  chỉ cần viết phần khác biệt.
- **Format là một bộ chạy stdin/stdout nhỏ, không phải plugin.** Kết quả được áp
  dụng dưới dạng diff tối thiểu để mark, fold và con trỏ không bị mất. Đầu ra rỗng
  bị bỏ qua thay vì xóa sạch buffer.
- **`winborder = "rounded"`**, giữ border tường minh ở những plugin không tuân theo nó.
- **Đóng cặp theo cây cú pháp, tắt trong oil.** `check_ts = true` tránh đóng cặp ở
  những ngữ cảnh như chuỗi; buffer oil chứa tên file nên việc đóng cặp bị tắt ở đó.
  Chỉ Lua có mục `ts_config` vì đó là ngôn ngữ duy nhất ở đây cần đến; hãy thêm một
  mục khi thêm ngôn ngữ mới.
- **Đóng buffer an toàn.** `<leader>bd` không bao giờ đóng một cửa sổ chia và từ
  chối đóng buffer chưa lưu.
- **UI tự viết, không phụ thuộc.** Bufferline và statusline không có phụ thuộc và
  không thể tự vô hiệu hóa: lỗi khi render được bắt lại và chỉ báo một lần.
- **Clipboard đi theo mọi lần yank và xóa** (`unnamedplus`). Tiện, nhưng một lần xóa
  sẽ ghi đè thứ bạn vừa copy.

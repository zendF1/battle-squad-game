# Client: quân hàm có điểm mỗi bậc riêng — 2026-12-09

## Phạm vi

Đồng bộ client với thang quân hàm đã duyệt trong server `docs/specs/2026-11-21-progressive-rank-ladder.md`. Không đổi mỹ thuật, layout, thứ tự quân hàm, lịch/quota bot, MMR hoặc dữ liệu người chơi.

Repo `git@github.com:zendF1/battle-squad-game.git` đã clone vào `/root/projects/battle-squad-game`. Nhánh làm việc `feat/progressive-rank-ladder` bắt đầu từ `origin/feat/dev` tại `806a5599b4605a42535ecc02f17e9b238fb4349d`. Đây không phải bản macOS/iOS đã phân phối.

## Quy tắc đọc dữ liệu

- `GameData.division_points(grade_id)` đọc `grades.list[]` của quân hàm đó. Giá trị là width tuyệt đối, không nhân/scale với root.
- Chỉ kế thừa `grades.divisionPoints` khi entry không có trường `divisionPoints` (payload server cũ).
- Trường riêng có giá trị 0, âm hoặc sai kiểu không được thay bằng root; 0 dùng cho tướng. Các phép chia đều có guard, tướng/Đại tá 1 không có thanh phải lấp tiếp.
- `GameData.division_points()` không truyền ID vẫn đọc root, giữ hợp đồng cho caller legacy cần giá trị global.
- `RankModel.of_points`, `division_start`, `progress`, `progress_text` cùng dùng width riêng của quân hàm. Điểm âm bị kẹp ở bậc thấp nhất; điểm trên đỉnh ở Đại tá 1.
- Ví dụ: Binh nhất có `minPoints=300`, width 200; 400 điểm là Binh nhất 3 · 100/200; 500 điểm bắt đầu Binh nhất 2. Đại tá 2 từ 28700, 29400 điểm hiển thị 700/1.400; Đại tá 1 từ 30100.
- Grade/division có trong `/rank/me` và MatchEnded vẫn là dữ liệu authoritative. Fallback khi thiếu trường phải khớp ngưỡng mới. Match đang pin gamedata cũ giữ luật cũ đến lúc `end_match`, lobby mới đọc bảng mới; không tự chuyển luật giữa trận.
- Cột thang rank, thưởng, pips, popup thăng/hạ tiếp tục dùng helper/model chung; không hardcode các hệ số mới vào UI.

## Kiểm chứng

`tests/fixtures/rank_grades_progressive.json` được xuất từ Go `internal/api/gamedata.Build(gamedata.NewSnapshot(nil)).Grades` ở checkout server thực, không tự viết lại một bảng phản hồi giả. Các test cũ vẫn dùng `gamedata.json` không có width từng entry để kiểm tra tương thích ngược.

`tests/unit/test_rank_progressive.gd` kiểm tra biên 42 bậc, điểm âm/rất lớn, điểm đầu bậc, thanh tiến độ và text, clamp, tướng width 0, fallback trường thiếu, trường sai kiểu, root tùy chỉnh không scale width riêng, rank chip, popup, pips, cột thang và version pinning.

Dùng Godot headless, user data riêng và endpoint `127.0.0.1:1` để không gọi API production. Có RED/GREEN thật riêng cho of_points và progress. Kết quả chi tiết trong báo cáo `/root/reports/battle-squad/client-progressive-rank-ladder.md`.

## Cổng phát hành

Sửa source hoặc export `.pck` không có nghĩa là app macOS/iOS trên máy người chơi đã được cập nhật. Trước khi bật server mới phải build/phân phối client phù hợp và xác nhận đang dùng bản mới. Native Google sign-in chỉ có binary macOS/iOS; test Linux không xác minh được plugin hoặc chữ ký app. Không rolling các process server dùng width cũ/mới lẫn nhau; giữ điểm và mùa hiện tại theo spec server.

`origin/feat/dev` còn nhiều thay đổi hình ảnh/rig/camera chưa nằm trong main. Không coi việc phát hành fix rank là quyền phát hành toàn bộ phần dev chưa release: cần giữ phạm vi tích hợp có chủ đích. Bản vá worker retention đang chạy trên production cũng phải được giữ lại khi tích hợp server mới.

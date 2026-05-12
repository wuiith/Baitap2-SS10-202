
-- 1. KHỞI TẠO CẤU TRÚC BẢNG VÀ DỮ LIỆU GIẢ LẬP (500.000 DÒNG)

-- xóa bảng cũ nếu đã tồn tại
drop table if exists patients;

-- tạo bảng patients (chưa có index cho cột phone)
create table patients (
    patient_id int primary key auto_increment,
    full_name varchar(100),
    phone varchar(20),
    address varchar(255),
    created_at timestamp default current_timestamp
);

set sql_safe_updates = 0;
-- tạo procedure để chèn tự động 500.000 dòng dữ liệu mẫu
drop procedure if exists seed_patients;
delimiter //
create procedure seed_patients()
begin
    declare i int default 1;
    -- tắt check log và autocommit để tăng tốc độ chèn dữ liệu ban đầu
    set autocommit = 0;
    while i <= 500000 do
        insert into patients (full_name, phone, address) 
        values (
            concat('bệnh nhân ', i), 
            concat('09', floor(rand() * 90000000 + 10000000)), 
            'địa chỉ mẫu, hà nội'
        );
        -- commit sau mỗi 10.000 dòng để tránh tràn bộ nhớ
        if i % 10000 = 0 then
            commit;
        end if;
        set i = i + 1;
    end while;
    commit;
    set autocommit = 1;
end //
delimiter ;

-- thực thi chèn 500k dòng (lưu ý: quá trình này có thể mất vài phút tùy máy)
call seed_patients();

-- 2. KIỂM TRA HIỆU NĂNG TRUY VẤN (SELECT)

-- khi chưa có index:
-- dùng explain để xem kế hoạch thực thi (kết quả thường là type: ALL)
explain select * from patients where phone = '0912345678';
-- đo thời gian thực tế (ghi lại kết quả: ví dụ 0.8s)
select * from patients where phone = '0912345678';

-- tiến hành tạo index cho cột phone
create index idx_phone on patients(phone);

-- sau khi đã có index:
-- dùng explain để kiểm tra (kết quả thường là type: ref hoặc const)
explain select * from patients where phone = '0912345678';
-- đo thời gian thực tế (ghi lại kết quả: ví dụ 0.001s)
select * from patients where phone = '0912345678';

-- 3. KIỂM TRA HIỆU NĂNG GHI (INSERT) - SỰ ĐÁNH ĐỔI

-- tạo procedure chèn 1.000 dòng để đo thời gian ghi
drop procedure if exists test_insert_speed;
delimiter //
create procedure test_insert_speed()
begin
    declare i int default 1;
    while i <= 1000 do
        insert into patients (full_name, phone, address) 
        values ('bệnh nhân mới', '0888888888', 'địa chỉ test');
        set i = i + 1;
    end while;
end //
delimiter ;

-- đo tốc độ ghi khi ĐANG CÓ index
-- ghi lại thời gian thực thi lệnh call này
call test_insert_speed();

-- đo tốc độ ghi khi XÓA index
drop index idx_phone on patients;
-- ghi lại thời gian thực thi lệnh call này để so sánh
call test_insert_speed();

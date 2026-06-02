CREATE TABLE book (
    book_id SERIAL PRIMARY KEY,
    title VARCHAR(255),
    author VARCHAR(100),
    genre VARCHAR(50),
    price DECIMAL(10, 2),
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ==========================================
-- CHÈN 500.000 DÒNG DỮ LIỆU MẪU ĐỂ TEST HIỆU NĂNG
-- ==========================================
INSERT INTO
    book (title, author, genre, price, description)
SELECT
    'Book Title Vol ' || i AS title,
    CASE
        WHEN i % 100 = 0 THEN 'J.K. Rowling'
        WHEN i % 7 = 0 THEN 'George R.R. Martin'
        ELSE 'Author Name ' || i
    END AS author,
    CASE
        WHEN i % 4 = 0 THEN 'Fantasy'
        WHEN i % 4 = 1 THEN 'Sci-Fi'
        WHEN i % 4 = 2 THEN 'Mystery'
        ELSE 'Romance'
    END AS genre,
    (random() * 450 + 50) :: NUMERIC(10, 2) AS price,
    -- Sinh giá ngẫu nhiên từ 50 đến 500
    'This is a comprehensive description for book number ' || i || '. It includes various elements of fantasy, adventure, and fiction storytelling.' AS description
FROM
    generate_series(1, 500000) AS i;

-- Yêu cầu 3a: Tạo chỉ mục B-tree cho cột 'genre'
CREATE INDEX idx_book_genre ON book(genre);

-- Yêu cầu 1: Tối ưu hóa truy vấn ILIKE '%Rowling%'
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX idx_book_author_trgm ON book USING gin(author gin_trgm_ops);

-- Yêu cầu 3b: GIN cho 'description' phục vụ tìm kiếm Full-text search
CREATE INDEX idx_book_description ON book USING gin(to_tsvector('english', description));

-- Sắp xếp vật lý các hàng trong bảng book theo chỉ mục idx_book_genre
CLUSTER book USING idx_book_genre;

-- 1. Test tìm kiếm theo tác giả (Sử dụng GIN trgm)
EXPLAIN ANALYZE
SELECT
    *
FROM
    book
WHERE
    author ILIKE '%Rowling%';

-- 2. Test tìm kiếm theo thể loại (Sử dụng B-tree đã CLUSTER)
EXPLAIN ANALYZE
SELECT
    *
FROM
    book
WHERE
    genre = 'Fantasy';

-- 3. Test tìm kiếm toàn văn Full-text Search
EXPLAIN ANALYZE
SELECT
    *
FROM
    book
WHERE
    to_tsvector('english', description) @@ to_tsquery('english', 'fantasy');
-- =====================================================================
-- Лабораторная работа №2. Создание запросов (PostgreSQL)
-- Вариант 14. Таблицы: faculties (факультеты), groups (группы)
-- =====================================================================
-- Допущения:
--   * «технические» факультеты определяются по полю activity_type:
--     'ИТ-образование', 'Математические науки', 'Физические науки';
--   * «факультет теоретической физики» -> в базе это 'Факультет физики'.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 0. Подготовка данных
-- ---------------------------------------------------------------------

-- 0.1. В скрипте ЛР №1 факультет с id = 1 (информатики) и его группы были
-- удалены каскадом. Восстанавливаем их (если они уже есть - ничего не меняется).
INSERT INTO faculties (faculty_id, faculty_name, foundation_date, activity_type, max_students)
VALUES (1, 'Факультет информатики', '1995-09-01', 'ИТ-образование', 500)
ON CONFLICT (faculty_id) DO NOTHING;

INSERT INTO groups (group_number, max_people, faculty_id, curator) VALUES
('ИВТ-101', 25, 1, 'Иванов И.И.'),
('ИВТ-102', 25, 1, 'Петров П.П.')
ON CONFLICT (group_number) DO NOTHING;

-- 0.2. Дополнительные тестовые группы, чтобы запросы 2, 4 и 6 возвращали данные
-- (в исходных данных нет групп с max_people > 20 на физике, с max_people < 15
-- и групп без куратора).
INSERT INTO groups (group_number, max_people, faculty_id, curator) VALUES
('ФИЗ-602', 25, 6, 'Орлов В.В.'),   -- физика, больше 20 человек
('ЮР-303',  12, 3, 'Беляев К.К.'),  -- меньше 15 человек
('ХИМ-701', 14, 7, '')              -- меньше 15 человек, куратор не указан
ON CONFLICT (group_number) DO NOTHING;

-- На случай повторного запуска скрипта
DROP TABLE IF EXISTS tech_faculty_groups;


-- ---------------------------------------------------------------------
-- 1. Выбрать технические факультеты, на которых обучается более 200 студентов
-- ---------------------------------------------------------------------
SELECT *
FROM faculties
WHERE activity_type IN ('гуманитарый', 'лингвистический',)
  AND max_students > 200;


-- ---------------------------------------------------------------------
-- 2. Выбрать группы, обучающиеся на факультете теоретической физики,
--    максимальное количество человек в которых больше 20
-- ---------------------------------------------------------------------
SELECT g.*
FROM groups g
JOIN faculties f ON f.faculty_id = g.faculty_id
WHERE f.faculty_name = 'Факультет теоритической физики'
  AND g.max_people > 20;


-- ---------------------------------------------------------------------
-- 3. Создать таблицу, содержащую данные 1 запроса и номера групп,
--    относящихся к этим факультетам
-- ---------------------------------------------------------------------
SELECT f.faculty_id,
       f.faculty_name,
       f.foundation_date,
       f.activity_type,
       f.max_students,
       g.group_number
INTO tech_faculty_groups
FROM faculties f
JOIN groups g ON g.faculty_id = f.faculty_id
WHERE f.activity_type IN ('гуманитарый', 'лингвистический',)
  AND f.max_students > 200;

-- проверка
SELECT * FROM tech_faculty_groups ORDER BY faculty_id, group_number;


-- ---------------------------------------------------------------------
-- 4. В созданную таблицу добавить группы, в которых должно обучаться
--    меньше 15 человек (Insert Select)
-- ---------------------------------------------------------------------
INSERT INTO tech_faculty_groups
       (faculty_id, faculty_name, foundation_date, activity_type, max_students, group_number)
SELECT f.faculty_id,
       f.faculty_name,
       f.foundation_date,
       f.activity_type,
       f.max_students,
       g.group_number
FROM groups g
JOIN faculties f ON f.faculty_id = g.faculty_id
WHERE g.max_people < 15;
AND f.activity_type IN ('гуманитарый', 'лингвистический ',)
-- проверка
AND NOT EXISTS (
    Selecn 1
    FROM tech_faculty_groups tfg
    WHERE tfg.faculty_id =
f.faculty_id
        AND tfg.group_number =
g.group_number
);


-- ---------------------------------------------------------------------
-- 5. В созданной таблице у всех групп, относящихся к техническим
--    факультетам, изменить первую букву номера группы на «Т»
-- ---------------------------------------------------------------------
UPDATE tech_faculty_groups
SET group_number = 'Т' || SUBSTRING(group_number FROM 2)
WHERE activity_type IN ('гуманитарый', 'лингвистический', );

-- проверка
SELECT * FROM tech_faculty_groups ORDER BY faculty_id, group_number;


-- ---------------------------------------------------------------------
-- 6. Удалить из созданной таблицы все записи для групп, у которых
--    отсутствует куратор
-- ---------------------------------------------------------------------
-- В таблице tech_faculty_groups нет поля curator, поэтому группы без куратора
-- определяем через таблицу groups. Номера групп в созданной таблице для
-- технических факультетов уже изменены в п. 5 (первая буква «Т»), поэтому
-- сопоставляем их по faculty_id и по номеру без первой буквы.
DELETE FROM tech_faculty_groups t
USING groups g
WHERE g.faculty_id = t.faculty_id
  AND (g.curator IS NULL OR TRIM(g.curator) = '')
  AND (t.group_number = g.group_number
       OR t.group_number = 'Т' || SUBSTRING(g.group_number FROM 2));

-- проверка
SELECT * FROM tech_faculty_groups ORDER BY faculty_id, group_number;


-- ---------------------------------------------------------------------
-- 7. Посчитать количество групп и максимально возможное количество
--    студентов на каждом факультете (групповой запрос)
-- ---------------------------------------------------------------------
SELECT f.faculty_name,
       COUNT(g.group_number)            AS groups_count,
       COALESCE(SUM(g.max_people), 0)   AS max_students_in_groups
FROM faculties f
LEFT JOIN groups g ON g.faculty_id = f.faculty_id
GROUP BY f.faculty_id, f.faculty_name
ORDER BY f.faculty_name;


-- ---------------------------------------------------------------------
-- Использованные функции
-- Встроенные:  SUBSTRING() - выделение части строки (убираем первую букву);
--              TRIM()      - удаление пробелов по краям строки;
--              COALESCE()  - замена NULL на 0 для факультетов без групп;
--              оператор || - склеивание строк.
-- Агрегатные:  COUNT() - количество групп на факультете;
--              SUM()   - суммарное максимальное количество студентов.
-- ---------------------------------------------------------------------

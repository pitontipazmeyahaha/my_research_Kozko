% hello_world.m
% Тестовый скрипт проверки работы MATLAB (Hello World).
% Создан как новый скрипт для проверки подключения MATLAB через ResearcherOS / MCP-сервер.
% Не затрагивает существующий код Селлмейера и файлы модели Adachi (1989).

clc;
clear;
close all;

fprintf('Hello, World!\n');
fprintf('------------------------------\n');
fprintf('MATLAB версия: %s\n', version);
fprintf('MATLAB корень (matlabroot): %s\n', matlabroot);
fprintf('Текущая папка: %s\n', pwd);
fprintf('Дата/время: %s\n', datestr(now));

% Проверка арифметики
a = 2;
b = 3;
c = a + b;
fprintf('Тест арифметики: 2 + 3 = %d\n', c);

disp('Тестовый скрипт hello_world.m выполнен успешно.');

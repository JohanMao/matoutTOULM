function saveHotToColorTable(filename, nColors)
% saveHotToColorTable
% 将 MATLAB hot(nColors) colormap 保存为 3D Slicer 可读取的 .ctbl 文件。
%
% 用法：
%   saveHotToColorTable('matlab_hot_256.ctbl', 256);

    if nargin < 1 || isempty(filename)
        filename = 'matlab_hot_256.ctbl';
    end

    if nargin < 2 || isempty(nColors)
        nColors = 256;
    end

    if nColors < 2
        error('nColors must be at least 2.');
    end

    if ~endsWith(filename, '.ctbl', 'IgnoreCase', true)
        filename = [filename, '.ctbl'];
    end

    outDir = fileparts(filename);
    if ~isempty(outDir) && ~exist(outDir, 'dir')
        mkdir(outDir);
    end

    % MATLAB colormap 的 RGB 范围是 [0, 1]，需要转换为 Slicer 使用的 [0, 255]
    cmap = hot(nColors);

    fid = fopen(filename, 'w');
    if fid == -1
        error('Cannot create color table file: %s', filename);
    end

    fprintf(fid, '# MATLAB hot(%d) color table for 3D Slicer\n', nColors);
    fprintf(fid, '# Format: index name R G B A\n');
    fprintf(fid, '# R/G/B/A range: 0-255\n');

    for i = 1:nColors
        rgb = round(cmap(i, :) * 255);

        % .ctbl 常用 index 从 0 开始；A=255 表示完全不透明
        fprintf(fid, '%d hot_%03d %d %d %d %d\n', ...
            i-1, i, rgb(1), rgb(2), rgb(3), 255);
    end

    fclose(fid);

    fprintf('Successfully saved 3D Slicer color table: %s\n', filename);
    fprintf('Number of colors: %d\n', nColors);
end
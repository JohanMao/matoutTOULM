clear; clc; close all;
fprintf('Building 2D ULM image\n');
dataPath = 'D:\Codefield\ultrasound\Mon2603\data';
matout_path = 'D:\Codefield\ultrasound\Mon2603\data\MATOUT\MatOut_multi_sag7.mat';
% matout_path = 'D:\Codefield\ultrasound\Mon2603\data\MATOUT\MatOut_multi_cor.mat';
load(matout_path, 'UF', 'ULM', 'MatOut');

%% 
pitch = 0.3/1000;
f0 = 3e6;
c = 1540;
lambda = c/f0;
Nelements = 128;
[M,N] = size(MatOut);

Width = lambda * floor(N/10);
% Width = pitch * floor(N/10);

Depth = lambda * floor(M/10);

z = linspace(0,Depth,M).*1000;
x = linspace(0,Width,N).*1000;

dx = abs(x(2)-x(1));
dz = abs(z(2)-z(1));
fprintf('ULM matrix size: M=%d, N=%d\n', M, N);
fprintf('x range: %.4f - %.4f mm, dx = %.6f mm\n', min(x), max(x), dx);
fprintf('z range: %.4f - %.4f mm, dz = %.6f mm\n', min(z), max(z), dz);

%   targetPlane - (可选) 字符串，指定投影切面：
%                 'Sagittal' (矢状面，黄窗)
%                 'Coronal'  (冠状面，绿窗)
%                 'Axial'    (水平面，红窗)
targetPlane = 'Sagittal';
planeTag = lower(targetPlane);
outDir = 'D:\Codefield\ultrasound\Mon2603\matoutTOULM\result';
output_raw_name = fullfile(outDir, sprintf('ULM_raw_matout_%s.nii', planeTag));
output_no_norm_name = fullfile(outDir, sprintf('ULM_display_no_norm_%s.nii', planeTag));
output_norm_name = fullfile(outDir, sprintf('ULM_display_norm_%s.nii', planeTag));
output_tiff_name = fullfile(outDir, sprintf('ULM_display_no_norm_%s.tif', planeTag));
hot_table_name = fullfile(outDir, 'matlab_hot_256.ctbl');

%原始matout
ULM_raw = single(MatOut);
fprintf('ULM_raw value range: [%.6g, %.6g]\n', min(ULM_raw(:)), max(ULM_raw(:)));

IntPower = 1/2;
SigmaGauss = 0.3;
ULM_disp = single(MatOut);
ULM_disp(ULM_disp < 0) = 0;
ULM_disp = ULM_disp .^ IntPower;
ULM_disp = imgaussfilt(ULM_disp, 0.01);
if SigmaGauss > 0
    ULM_disp = imgaussfilt(ULM_disp, SigmaGauss);
end

ULM_no_norm = ULM_disp;
fprintf('ULM_no_norm value range: [%.6g, %.6g]\n', ...
    min(ULM_no_norm(:)), max(ULM_no_norm(:)));

ULM_norm = ULM_disp;
vmax = max(ULM_norm(:)) * 0.8;
ULM_norm(ULM_norm > vmax) = vmax;
ULM_norm = ULM_norm - min(ULM_norm(:));
if max(ULM_norm(:)) > 0
    ULM_norm = ULM_norm ./ max(ULM_norm(:));
else
    warning('ULM_norm 最大值为 0，无法归一化。');
end
fprintf('ULM_norm value range: [%.6g, %.6g]\n', min(ULM_norm(:)), max(ULM_norm(:)));

figure(1);
imagesc(x, z, ULM_disp);
axis image;
colormap(gca, hot(256));
title('ULM intensity display');
xlabel('Lateral Distance (mm)');
ylabel('Axial Distance (mm)');

caxis(caxis * 0.8);
% clbar = colorbar;
clbar.Label.String = 'sqrt-smoothed ULM intensity';
ca = gca;
ca.Position = [.08 .08 .78 .86];

% 导出当前 figure 为 TIFF
exportgraphics(gcf, output_tiff_name, 'Resolution', 600);

% 导出三个 NIfTI
saveULMtoNifti(ULM_raw, x, z, output_raw_name, targetPlane);
saveULMtoNifti(ULM_no_norm, x, z, output_no_norm_name, targetPlane);
saveULMtoNifti(ULM_norm, x, z, output_norm_name, targetPlane);

% 导出 MATLAB hot(256) 为 3D Slicer 可读 color table
saveHotToColorTable(hot_table_name, 256);

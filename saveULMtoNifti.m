function saveULMtoNifti(MatOut, x, z, filename, targetPlane, pseudoThicknessMM)
% saveULMtoNifti - 将 ULM 2D 强度图转换为 3D Slicer 完美识别的单层 NIfTI 文件
%
% 输入参数:
%   MatOut      - 2D 强度矩阵 (double)
%   x           - 横向坐标向量 (mm)
%   z           - 纵轴/深度坐标向量 (mm)
%   filename    - 保存的文件名 (例如: 'ulm_result.nii')
%   targetPlane - (可选) 字符串，指定投影切面：
%                 'Sagittal' (矢状面，黄窗)
%                 'Coronal'  (冠状面，绿窗)
%                 'Axial'    (水平面，红窗)
%                 如果不填，默认输出为矢状面。
%   pseudoThicknessMM - 单层伪厚度，单位 mm，可选，默认 1.0 mm。
%                       这不是 ULM 的真实成像厚度，只是为了让 Slicer
%                       把 2D 图像当作一个单层 3D volume 读取。

    % 参数校验与默认设置
    if nargin < 5 || isempty(targetPlane)
        targetPlane = 'Sagittal';
    end

    if nargin < 6 || isempty(pseudoThicknessMM)
        pseudoThicknessMM = 1.0;
    end
    
    if ndims(MatOut) ~= 2
        error('MatOut must be a 2D matrix. Current ndims(MatOut) = %d.', ndims(MatOut));
    end
    
    [M, N] = size(MatOut);
    
    if numel(x) ~= N
        error('Length of x must match the number of columns in MatOut. numel(x) = %d, N = %d.', numel(x), N);
    end

    if numel(z) ~= M
        error('Length of z must match the number of rows in MatOut. numel(z) = %d, M = %d.', numel(z), M);
    end
    
    if numel(x) < 2 || numel(z) < 2
        error('x and z must each contain at least two points to compute spacing.');
    end

    if ~(endsWith(filename, '.nii', 'IgnoreCase', true) || ...
         endsWith(filename, '.nii.gz', 'IgnoreCase', true))
        filename = [filename, '.nii'];
    end
    
    % 计算物理间距
    dx = abs(x(2) - x(1)); 
    dz = abs(z(2) - z(1));
    
    if dx <= 0 || dz <= 0
        error('Invalid spacing. Please check x and z coordinates. dx = %.6g, dz = %.6g.', dx, dz);
    end

    % 维度转换 (MATLAB 绘图习惯 -> 医学影像笛卡尔坐标)
    % 将 MatOut(row, col) 转置为 (x, z)
%     data_2d = single(MatOut'); 
    data_2d = single(flipud(MatOut)');
%     data_2d = single(flipud(fliplr(MatOut))');
    
    % 根据目标平面插入单层伪维度
    % Slicer 的 RAS 坐标可以简单理解为：
    %   X：左右方向
    %   Y：前后方向
    %   Z：上下方向
    %
    % 对于 2D ULM 图像，需要人为插入一个单层厚度，
    % 使其成为 Slicer 可读取的 3D volume。
    switch lower(targetPlane)
        case {'sagittal', 's'}
            % 矢状面：图像位于 Y-Z 平面，垂直于 X 方向
            data_3d = reshape(data_2d, [1, size(data_2d, 1), size(data_2d, 2)]);
            pixel_dims = [pseudoThicknessMM, dx, dz];

        case {'coronal', 'c'}
            % 冠状面：图像位于 X-Z 平面，垂直于 Y 方向
            data_3d = reshape(data_2d, [size(data_2d, 1), 1, size(data_2d, 2)]);
            pixel_dims = [dx, pseudoThicknessMM, dz];

        case {'axial', 'a'}
            % 横断面：图像位于 X-Y 平面，垂直于 Z 方向
            data_3d = reshape(data_2d, [size(data_2d, 1), size(data_2d, 2), 1]);
            pixel_dims = [dx, dz, pseudoThicknessMM];

        otherwise
            error('Unknown targetPlane: %s. Please use Sagittal, Coronal, or Axial.', targetPlane);
    end

    % 借助临时文件生成标准的 NIfTI Info 
    temp_name = fullfile(tempdir, 'temp_ulm_header_maker.nii');
    if exist(temp_name, 'file'), delete(temp_name); end
    
    niftiwrite(data_3d, temp_name);
    info = niftiinfo(temp_name);
    delete(temp_name);
    
    % 写入 spacing 和数据类型
    info.PixelDimensions = pixel_dims;
    info.Datatype = 'single';
    try
        info.SpaceUnits = 'Millimeter';
    catch
    end
    
    % 安全覆盖检查与最终保存
    if exist(filename, 'file')
        try
            delete(filename);
        catch
            error('Cannot overwrite file: %s. Please check whether it is opened by 3D Slicer or another program.', filename);
        end
    end
    
    niftiwrite(data_3d, filename, info);
    fprintf('Successfully exported single-slice 3D NIfTI（%s）: %s\n', targetPlane, filename);
end
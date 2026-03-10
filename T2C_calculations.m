clc;
clear;
close all

%% Read File & Pre-allocation
folderpath = 'C:\Users\rainx\OneDrive\Documents\MATLAB\T2C images';
files = dir(fullfile(folderpath, '*.jpg'));
files = files(contains({files.name}, 'Pre-Stretch') | contains({files.name}, 'End of Hold'));

nimage = length(files);

ruler = zeros(nimage, 2, 2);
midpt = zeros(nimage, 2);
pixelratio = zeros(nimage, 1);
angle = zeros(nimage, 1);

%% Image alignment confirmation
for i = 1:nimage
    img = imread(fullfile(folderpath, files(i).name));
    figure('Name', sprintf('image %d', i))
    imshow(img)
    hold on;

    h1 = drawpoint('Label', 'Ruler 1', 'Color', 'y');
    h2 = drawpoint('Label', 'Ruler 2', 'Color', 'y');
    uiwait(msgbox('Adjust points then click ok'));

    ruler(i,1,:) = h1.Position;
    ruler(i,2,:) = h2.Position;

    midpt(i,:) = (h1.Position + h2.Position) / 2;
    d = h2.Position - h1.Position;
    pixelratio(i) = norm(d) / 5;     %the line is drawn from 3cm to 8cm on ruler, result is pixel/cm
    angle(i) = atan2(d(2), d(1));

    close;
end

% Calculate Means and Standard Deviations
meanpixratio = mean(pixelratio);
stdpixratio  = std(pixelratio);

meanangle = mean(angle);
stdangle  = std(angle);

meanmidpt = mean(midpt, 1); % [mean_X, mean_Y]
stdmidpt  = std(midpt);     % [std_X,  std_Y]

% Print to Command Window
fprintf('Pixel Ratio : Mean = %8.4f | Std = %8.4f\n', meanpixratio, stdpixratio);
fprintf('Angle (rad) : Mean = %8.4f | Std = %8.4f\n', meanangle, stdangle);
fprintf('Midpoint X  : Mean = %8.4f | Std = %8.4f\n', meanmidpt(1), stdmidpt(1));
fprintf('Midpoint Y  : Mean = %8.4f | Std = %8.4f\n', meanmidpt(2), stdmidpt(2));


%% SECTION 3: collect points from only Pre-stretch and End of Hold images
cases = {'Rect', 'Hole', 'Dogbone'};
rate  = {'Slow', 'Medium', 'Fast'};

entries = struct();

for c = 1:length(cases)
    for r = 1:length(rate)

        for i = 1:numel(files)

            if contains(files(i).name,cases{c}) && contains(files(i).name,rate{r})

                img = imread(fullfile(folderpath, files(i).name));
                figure('Name', sprintf('%s / %s / %s', cases{c}, rate{r}, files(i).name));
                imshow(img); hold on;

                h = gobjects(8,1);
                for k = 1:8
                    h(k) = drawpoint('Label', sprintf('P%d', k), 'Color', 'g');
                end

                uiwait(msgbox('Adjust points, then OK'));

                fname = matlab.lang.makeValidName(files(i).name);

                entries.(fname).cases = cases{c};
                entries.(fname).rate  = rate{r};

                for k = 1:8
                    entries.(fname).pointID(k) = k;
                    entries.(fname).pos(k,:)   = h(k).Position;
                end

                close;
            end
        end
    end
end
%% Section 4 Strain Field Calculation
names = fieldnames(entries);
results = struct();


for c = 1:length(cases)
    for r = 1:length(rate)

        a = zeros(8,2);
        x = zeros(8,2);

        for i = 1:numel(names)

            e = entries.(names{i});

            if contains(e.cases,cases{c}) && contains(e.rate,rate{r})

                if contains(names{i},'Pre_Stretch')
                    Oa = [1,1];
                    for j = 1:8
                        a(j,:) = e.pos(j,:) - Oa;
                    end
                end

                if contains(names{i},'EndofHold')
                    for j = 1:8
                        x(j,:) = e.pos(j,:) - Oa;
                    end
                end

            end
        end

        u = x - a;

        for j = 1:8
            a1 = a(j,1); a2 = a(j,2);
            u1 = u(j,1); u2 = u(j,2);

            exx = u1/a1 + 0.5*((u1/a1)^2 + (u2/a1)^2);
            eyy = u2/a2 + 0.5*((u1/a2)^2 + (u2/a2)^2);
            exy = 0.5*(u1/a2 + u2/a1 + (u1/a1)*(u1/a2) + (u2/a1)*(u2/a2));

            ex = sqrt(1+2*exx) - 1;
            ey = sqrt(1+2*eyy) - 1;
            axy = asin(2*exy/ (sqrt(1+2*exx)*sqrt(1+2*eyy)) );

            results.(cases{c}).(rate{r}).exx(j) = exx;
            results.(cases{c}).(rate{r}).eyy(j) = eyy;
            results.(cases{c}).(rate{r}).exy(j) = exy;
            results.(cases{c}).(rate{r}).ex(j) = ex;
            results.(cases{c}).(rate{r}).ey(j) = ey;
            results.(cases{c}).(rate{r}).axy(j) = axy;

            fprintf('%s | %s | P%d : exx = %.4f  exy = %.4f  eyy = %.4f ex = %.4f  ey = %.4f  axy = %.4f\n', cases{c}, rate{r}, j, exx, exy, eyy, ex, ey, axy);
        end

    end
end

% Paso 1: Cargar la imagen de las monedas
imagen = imread('monedas.jpeg'); % Cambia esto a tu imagen de entrada

% Paso 2: Convertir la imagen a escala de grises
imagen_gris = rgb2gray(imagen);

% Paso 3: Filtrar la imagen para reducir el ruido
imagen_filtrada = medfilt2(imagen_gris, [5, 5]);

% Paso 4: Detección de círculos (monedas)
[centros, radios] = imfindcircles(imagen_filtrada, [20 100], 'ObjectPolarity', 'bright', 'Sensitivity', 0.95, 'EdgeThreshold', 0.1);

% Paso 5: Crear la base de conocimiento (imágenes de las monedas)
nombres_monedas = {'1', '2', '5', '10', '20', '50'};
base_conocimiento = cell(6, 1);

% Cargar las imágenes de referencia de las monedas
for i = 1:6
    base_conocimiento{i} = imread([nombres_monedas{i}, '_moneda.jpg']); % Las imágenes deben estar en el formato "1_moneda.png", "2_moneda.png", etc.
    base_conocimiento{i} = rgb2gray(base_conocimiento{i}); % Convertir a escala de grises
    base_conocimiento{i} = imresize(base_conocimiento{i}, [50, 50]); % Reducir el tamaño de las imágenes de referencia
    base_conocimiento{i} = imbinarize(base_conocimiento{i}); % Binaria para facilitar la comparación
end

% Paso 6: Detectar las monedas y compararlas con la base de conocimiento
monedas_detectadas = zeros(1, 6); % Array para contar las monedas detectadas por denominación

% Umbral para la correlación cruzada (ajustar según el caso)
umbral_correlacion = 0.6; % Puedes ajustar este valor entre 0 y 1

% Paso 7: Detectar y comparar las monedas de manera secuencial (sin parfor)
for i = 1:length(radios)
    % Crear una máscara circular para extraer la región de la moneda
    [rows, cols] = size(imagen_gris);
    [X, Y] = meshgrid(1:cols, 1:rows);
    mask = (X - centros(i,1)).^2 + (Y - centros(i,2)).^2 <= radios(i)^2;

    % Extraer la imagen de la moneda usando la máscara
    moneda = imagen_gris .* uint8(mask);
    moneda_cortada = imcrop(imagen, [centros(i,1) - radios(i), centros(i,2) - radios(i), 2*radios(i), 2*radios(i)]);

    % Convertir la imagen recortada a escala de grises en caso de que no lo esté
    moneda_cortada = rgb2gray(moneda_cortada);

    % Redimensionar la imagen recortada para que tenga un tamaño similar al de las imágenes de referencia
    moneda_cortada_resize = imresize(moneda_cortada, [50, 50]);

    % Convertir la imagen recortada a binario (como las de la base de conocimiento)
    moneda_cortada_binaria = imbinarize(moneda_cortada_resize);

    % Paso 8: Comparar la moneda detectada con las imágenes de referencia en la base de conocimiento
    mejor_coincidencia = 0;
    denominacion = 0;
    
    % Comparación sin rotaciones (simplificado para mejorar la velocidad)
    for j = 1:6
        % Correlación cruzada para comparar las imágenes
        corr = normxcorr2(base_conocimiento{j}, moneda_cortada_binaria);
        [valor_max, ~] = max(abs(corr(:))); % Obtener el valor máximo de la correlación

        % Si encontramos una coincidencia mejor, actualizamos
        if valor_max > mejor_coincidencia
            mejor_coincidencia = valor_max;
            denominacion = j;
        end
    end

    % Paso 9: Contabilizar la moneda encontrada si la coincidencia es lo suficientemente alta
    if mejor_coincidencia > umbral_correlacion
        monedas_detectadas(denominacion) = monedas_detectadas(denominacion) + 1;
    end
end

% Paso 10: Mostrar los resultados
disp('Conteo de monedas detectadas por denominación:');
for i = 1:6
    fprintf('%s pesos: %d monedas\n', nombres_monedas{i}, monedas_detectadas(i));
end

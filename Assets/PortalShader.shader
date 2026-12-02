Shader "Custom/URP_Portal"
{
    Properties
    {
        [HDR] _CoreColor ("Cor do Centro (HDR)", Color) = (2.0, 0.5, 3.0, 1.0)
        [HDR] _EdgeColor ("Cor Externa (HDR)", Color) = (0.1, 0.6, 2.5, 1.0)
        _SwirlStrength ("Força da Espiral", Float) = 6.0
        _Speed ("Velocidade de Rotação", Float) = 3.0
        _Arms ("Quantidade de Braços da Espiral", Float) = 4.0
    }

    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" "RenderPipeline"="UniversalPipeline" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Off

        Pass
        {
            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv : TEXCOORD0;
            };

            struct Varyings
            {
                float4 positionHCS : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            CBUFFER_START(UnityPerMaterial)
                float4 _CoreColor;
                float4 _EdgeColor;
                float _SwirlStrength;
                float _Speed;
                float _Arms;
            CBUFFER_END

            Varyings vert(Attributes IN)
            {
                Varyings OUT;
                OUT.positionHCS = TransformObjectToHClip(IN.positionOS.xyz);
                OUT.uv = IN.uv;
                return OUT;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                // Centraliza as UVs para o intervalo [-1, 1]
                float2 centeredUV = (IN.uv - 0.5) * 2.0;

                // Converte para Coordenadas Polares (Distância e Ângulo)
                float dist = length(centeredUV);
                float angle = atan2(centeredUV.y, centeredUV.x);

                // Cria o padrão de espiral girando com o tempo
                float spiral = sin(angle * _Arms + dist * _SwirlStrength - _Time.y * _Speed);
                spiral = spiral * 0.5 + 0.5; // Normaliza para [0, 1]

                // Adiciona uma segunda camada de energia para dar profundidade
                float innerWave = cos(dist * 12.0 - _Time.y * (_Speed * 1.5)) * 0.5 + 0.5;
                float energy = lerp(spiral, innerWave, 0.4);

                // Máscara circular para cortar os cantos do Quad
                float circleMask = 1.0 - smoothstep(0.6, 1.0, dist);
                
                // Brilho intenso no núcleo central
                float coreGlow = 1.0 - smoothstep(0.0, 0.45, dist);

                // Mistura as cores
                half4 portalColor = lerp(_EdgeColor, _CoreColor, saturate(energy * 0.7 + coreGlow));
                
                // Aplica a transparência nas bordas externas
                portalColor.a = saturate(circleMask * (energy + 0.3));

                return portalColor;
            }
            ENDHLSL
        }
    }
}
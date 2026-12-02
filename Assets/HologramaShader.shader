Shader "Custom/URP_Holograma"
{
    Properties
    {
        [HDR] _HoloColor ("Cor do Holograma (HDR)", Color) = (0.0, 1.5, 2.0, 1.0)
        _ScanlineTiling ("Densidade das Linhas", Float) = 40.0
        _ScanlineSpeed ("Velocidade das Linhas", Float) = 3.0
        _FresnelPower ("Intensidade da Borda", Range(0.5, 8.0)) = 2.5
        _Alpha ("Transparência Base", Range(0.0, 1.0)) = 0.4
        _GlitchIntensity ("Intensidade do Glitch", Range(0.0, 0.2)) = 0.02
    }

    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" "RenderPipeline"="UniversalPipeline" }
        // Blending Aditivo cria o aspecto brilhante de luz projetada
        Blend SrcAlpha One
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
                float3 normalOS : NORMAL;
            };

            struct Varyings
            {
                float4 positionHCS : SV_POSITION;
                float3 positionWS : TEXCOORD0;
                float3 normalWS : TEXCOORD1;
                float3 viewDirWS : TEXCOORD2;
            };

            CBUFFER_START(UnityPerMaterial)
                float4 _HoloColor;
                float _ScanlineTiling;
                float _ScanlineSpeed;
                float _FresnelPower;
                float _Alpha;
                float _GlitchIntensity;
            CBUFFER_END

            Varyings vert(Attributes IN)
            {
                Varyings OUT;
                float3 pos = IN.positionOS.xyz;

                // Pequeno tremor (Glitch) periódico no eixo X
                float glitchTrigger = step(0.95, sin(_Time.y * 15.0));
                float glitchOffset = sin(pos.y * 50.0 + _Time.y * 60.0) * _GlitchIntensity * glitchTrigger;
                pos.x += glitchOffset;

                OUT.positionWS = TransformObjectToWorld(pos);
                OUT.positionHCS = TransformObjectToHClip(pos);
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);
                OUT.viewDirWS = GetWorldSpaceNormalizeViewDir(OUT.positionWS);

                return OUT;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                // Scanlines baseadas na altura no mundo (World Space Y)
                float scanline = sin((IN.positionWS.y * _ScanlineTiling) - (_Time.y * _ScanlineSpeed));
                scanline = step(0.0, scanline) * 0.5 + 0.5; // Suaviza entre 0.5 e 1.0

                // Flicker (piscada sutil de energia)
                float flicker = sin(_Time.y * 30.0) * 0.05 + 0.95;

                // Efeito Fresnel para destacar os contornos do modelo 3D
                float fresnel = pow(1.0 - saturate(dot(normalize(IN.normalWS), normalize(IN.viewDirWS))), _FresnelPower);

                half4 finalColor = _HoloColor * scanline * flicker;
                finalColor.a = saturate((_Alpha + fresnel) * scanline);

                return finalColor;
            }
            ENDHLSL
        }
    }
}
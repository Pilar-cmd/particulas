Shader "Custom/URP_AguaDeformada"
{
    Properties
    {
        _ShallowColor ("Cor Rasa", Color) = (0.1, 0.7, 0.8, 0.7)
        _DeepColor ("Cor Profunda", Color) = (0.0, 0.2, 0.4, 0.9)
        _FresnelPower ("Força do Brilho de Borda (Fresnel)", Range(0.5, 10.0)) = 3.0
        
        [Header(Configuracoes de Onda)]
        _WaveSpeed ("Velocidade da Onda", Float) = 2.0
        _WaveFrequency ("Frequência da Onda", Float) = 1.5
        _WaveAmplitude ("Altura da Onda (Amplitude)", Float) = 0.2
    }

    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" "RenderPipeline"="UniversalPipeline" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off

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
                float3 normalWS : TEXCOORD0;
                float3 viewDirWS : TEXCOORD1;
                float waveHeight : TEXCOORD2;
            };

            CBUFFER_START(UnityPerMaterial)
                float4 _ShallowColor;
                float4 _DeepColor;
                float _FresnelPower;
                float _WaveSpeed;
                float _WaveFrequency;
                float _WaveAmplitude;
            CBUFFER_END

            Varyings vert(Attributes IN)
            {
                Varyings OUT;

                // Deformação de Vértices (Ondas cruzadas em X e Z)
                float3 pos = IN.positionOS.xyz;
                float waveX = sin(pos.x * _WaveFrequency + _Time.y * _WaveSpeed);
                float waveZ = cos(pos.z * _WaveFrequency * 0.8 + _Time.y * _WaveSpeed * 1.2);
                
                float displacement = (waveX + waveZ) * 0.5 * _WaveAmplitude;
                pos.y += displacement;

                OUT.waveHeight = displacement;
                OUT.positionHCS = TransformObjectToHClip(pos);
                
                // Dados para iluminação/Fresnel
                float3 positionWS = TransformObjectToWorld(pos);
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);
                OUT.viewDirWS = GetWorldSpaceNormalizeViewDir(positionWS);

                return OUT;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                // Mistura cor rasa e profunda baseada na altura da onda
                float heightFactor = saturate((IN.waveHeight / _WaveAmplitude) * 0.5 + 0.5);
                half4 waterColor = lerp(_DeepColor, _ShallowColor, heightFactor);

                // Efeito Fresnel (bordas mais claras/reflexivas)
                float fresnel = pow(1.0 - saturate(dot(normalize(IN.normalWS), normalize(IN.viewDirWS))), _FresnelPower);
                
                half4 finalColor = lerp(waterColor, _ShallowColor * 1.5, fresnel);
                finalColor.a = lerp(waterColor.a, 1.0, fresnel * 0.5);

                return finalColor;
            }
            ENDHLSL
        }
    }
}
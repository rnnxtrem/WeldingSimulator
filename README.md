# Welding Simulator

Protótipo de treinamento 3D para soldagem, feito em Godot 4 / GDScript e direcionado a Android.

## Build atual: primeira fatia jogável

- Oficina 3D procedural com iluminação, materiais metálicos, área de bancada, máquina, cilindro e cortina de soldagem.
- Controle em primeira pessoa no celular: lado esquerdo para andar; lado direito para olhar.
- Colisão do personagem com chão, paredes e objetos através de CharacterBody3D.
- Primeiro exercício guiado: SMAW com eletrodo E6013 de 2,5 mm.
- Ajustes de corrente, velocidade de avanço, ângulo de trabalho e comprimento do arco.
- Animação visual de arco, clarão, faíscas e cordão de demonstração.
- Avaliação didática heurística com nota e indicação de parâmetro a rever.

## Executar

Abra a pasta no Godot 4.x e execute o projeto pelo botão Play.

## Controles

- Android: arraste a metade esquerda da tela para andar e a metade direita para olhar.
- Teclado: WASD ou setas para andar; arraste o mouse com botão esquerdo pressionado para olhar.
- Toque em **BANCADA** para abrir o exercício quando estiver perto da mesa.

## Limites técnicos

O avaliador é um modelo didático simples, não uma simulação termo-metalúrgica validada. O cordão visual é demonstrativo; ainda não calcula fluxo de poça, penetração, solidificação, tensões residuais nem defeitos por física. A ferramenta não substitui treinamento supervisionado, WPS, qualificação ou ensaio real. MIG/MAG e TIG ainda não estão implementados.

## Performance

A cena usa geometria procedural simples, Renderer Compatibility e luzes locais sem sombras para limitar o custo em dispositivos móveis.

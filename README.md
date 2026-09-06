# 📄 README.md - DecorAR

O **DecorAR** é uma aplicação web interativa baseada em Realidade Aumentada (RA) voltada para design de interiores e decoração. Utilizando a câmera do dispositivo em tempo real, a ferramenta permite testar cores de paredes, visualizar medidas simuladas do ambiente e posicionar quadros decorativos dinamicamente.

---

## ✨ Funcionalidades

1. **Simulação de Cores nas Paredes (`Cor`):**
   * Aplicação de filtros cromáticos sobre o vídeo da câmera com suporte a múltiplas cores (Bege, Branco, Cinza, Tons Pastéis, etc.).
   * Controle deslizante (*slider*) interativo para ajustar a opacidade e a intensidade da cor em tempo real.
2. **Ferramenta de Medição (`Medir`):**
   * Sobreposição visual de linhas métricas horizontais e verticais.
   * Estimativa automática calculada e exibida em metros quadrados ($m^2$).
3. **Galeria e Manipulação de Quadros (`Quadros`):**
   * Adição de quadros virtuais na tela a partir de modelos pré-definidos (Paisagem, Abstrato, Floral, Geométrico, etc.).
   * Movimentação livre via gestos de toque (`touch`) ou mouse (`drag and drop`).
   * Painel de controle dedicado para ajustes precisos de posicionamento (direcional por setas), redimensionamento (`+`/`-`) e remoção de elementos.

---

## 🛠️ Tecnologias Utilizadas

* **HTML5 / CSS3:** Estrutura e layout responsivo.
* **Tailwind CSS (via CDN):** Estilização rápida e componentes utilitários.
* **JavaScript (Vanilla):** Lógica da aplicação, gerenciamento de estado e manipulação do DOM.
* **MediaDevices API (`getUserMedia`):** Acesso direto à câmera do dispositivo (`facingMode: 'environment'`).

---

## 🚀 Como Executar o Projeto

Como a aplicação roda inteiramente no lado do cliente (*client-side*), você não precisa instalar dependências ou configurar servidores complexos:

1. Copie todo o código-fonte fornecido.
2. Crie um arquivo em seu computador chamado `index.html` e cole o código dentro dele.
3. Dê um duplo clique no arquivo para abri-lo em qualquer navegador moderno (Google Chrome, Microsoft Edge, Safari, etc.).
4. **Permita o acesso à câmera** quando o navegador solicitar para iniciar a experiência de realidade aumentada.

---

## 📱 Observações de Uso

* **Dispositivos Móveis:** Para uma melhor experiência imersiva de realidade aumentada apontando para paredes reais, recomenda-se abrir o arquivo em um smartphone utilizando navegadores compatíveis com acesso seguro à câmera (`HTTPS` ou ambiente local `localhost`/file).
* **Ambiente Local:** Caso abra via protocolo de arquivo direto (`file://`), alguns navegadores podem restringir o acesso à câmera por políticas de segurança. Se isso ocorrer, recomenda-se executar a página através de um servidor local simples (como a extensão *Live Server* do Visual Studio Code).

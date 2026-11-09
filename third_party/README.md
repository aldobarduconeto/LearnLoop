# Ajustes locais de compatibilidade

Estas cópias preservam as implementações e licenças originais dos plugins de
`flutter_inappwebview 6.1.5`. São selecionadas por `dependency_overrides` no
`pubspec.yaml`, sem modificar o cache global do Pub.

- `flutter_inappwebview_android` **1.1.3**: substitui as duas chamadas de
  `getDefaultProguardFile('proguard-android.txt')` por
  `proguard-android-optimize.txt`, aceito pelo AGP 9. Mantém as regras do plugin.
- `flutter_inappwebview_windows` **0.6.0**: remove `DEPENDS` da forma `TARGET`
  de `add_custom_command`, onde esse argumento é inválido (CMP0175), e usa
  `VERBATIM` e aspas no caminho do NuGet. Compila esse plugin com C++20 para
  usar as corrotinas padrão do C++/WinRT no MSVC atual, evitando STL1011
  de `<experimental/coroutine>` sem suprimir a verificação do compilador.

`windows/cmake/ensure_nuget.cmake` encontra o NuGet instalado ou prepara uma
cópia local ao build. Não é necessário alterar o PATH global do Windows.

Para atualizar estas cópias, compare com a versão upstream, preserve LICENSE
(e os avisos nos arquivos), reaplique somente os ajustes ainda necessários e
valide builds release Android e Windows. Remova os overrides quando uma versão
upstream compatível substituir integralmente estes ajustes.

A compilação C++20 também aplica correções de conformidade nos headers Windows:
remove qualificadores de classe redundantes em declarações de membros, torna
operadores de comparação `const`, declara o template dependente `always_false_v`
e corrige os helpers de conversão de caixa (referência mutável e remoção de um
retorno de variável inexistente em função `void`). Os algoritmos e o protocolo
de comunicação da WebView permanecem os mesmos.

O helper `join` também aceita o acumulador por valor para compatibilidade com
`std::accumulate` em C++20, que passa esse argumento como rvalue. A junção
preserva ordem e delimitador e evita reconstruções intermediárias com `operator+`.

- `flutter_local_notifications_windows` **3.1.1**: remove a dependência de
  `atlbase.h` (componente opcional ATL/MFC do Visual Studio). O único uso era
  `CW2A(wstr, CP_UTF8)` em `plugin.cpp`; substituído por `wstring_to_utf8()`
  via `WideCharToMultiByte` de `<windows.h>`, disponível em qualquer SDK
  Windows sem instalar ATL. Compilado com C++20 para consistência com os
  demais plugins C++/WinRT do projeto.

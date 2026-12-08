# Spark Tools

[English](README.md)

Programas auxiliares que o [Spark Browser](https://github.com/BadTonho/SparkBrowser) baixa sob
demanda, compilados e publicados aqui para poderem ser atualizados sem uma nova versão do Spark.

| Ferramenta | Para que o Spark a usa | Workflow | Manifesto |
|------------|------------------------|----------|-----------|
| FFmpeg (compilação LGPL) | Juntar as faixas separadas de vídeo e áudio de um stream, prévias dos downloads | [`ffmpeg.yml`](.github/workflows/ffmpeg.yml) | [`manifests/ffmpeg.json`](manifests/ffmpeg.json) |

## Como funciona

1. Um workflow compila a ferramenta a partir do código-fonte oficial, com a assinatura conferida,
   para cada sistema que o Spark suporta, e publica o resultado numa release deste repositório
   (`<ferramenta>-<versão>-<build>`), junto com o código-fonte e a licença.
2. O mesmo workflow escreve o **manifesto** da ferramenta: qual arquivo baixar em cada sistema, o
   tamanho e o SHA-256 dele, e o SHA-256 do programa que está dentro. O manifesto é assinado com a
   chave Ed25519 deste repositório e salvo em `manifests/`.
3. O Spark lê o manifesto da `main`, confere a assinatura com a chave pública embutida nele e só
   então baixa o arquivo, conferindo os dois hashes antes de usar o programa.

O Spark também carrega uma cópia do manifesto que valia quando ele foi compilado, então funciona
mesmo quando este repositório não pode ser acessado.

## Manifestos

```json
{
  "payload": "{\"schema\":1,\"tool\":\"ffmpeg\",\"serial\":1,...}",
  "signature": "<assinatura Ed25519 em base64 dos bytes do payload>"
}
```

O payload fica guardado como texto para que os bytes sejam exatamente os assinados. Dentro dele:

| Campo | Significado |
|-------|-------------|
| `schema` | Versão do formato, `1`. |
| `tool` | O nome da ferramenta, o mesmo do arquivo do manifesto. |
| `serial` | Aumenta em um a cada manifesto. O Spark nunca aceita um serial menor que um que já viu, então um manifesto antigo não pode ser reaproveitado. |
| `version`, `build` | A versão da ferramenta e o build dessa versão (a tag da release é `<ferramenta>-<versão>-<build>`). |
| `published` | Quando foi assinado (UTC). |
| `assets` | Uma entrada por sistema (`windows-x86_64`, `linux-x86_64`): `url`, `sha256` e `bytes` do download, e `program_sha256` do programa que está dentro. |

Para conferir um manifesto à mão (precisa de `jq` e OpenSSL 3):

```sh
scripts/verify-manifest.sh manifests/ffmpeg.json
```

## Publicar um novo build

Rode o workflow da ferramenta pela aba **Actions** (ou `gh workflow run ffmpeg.yml -f version=9.1 -f build=4`).
Use um número de build novo a cada execução; a tag da release não pode existir ainda. Quando o
workflow termina, o novo manifesto está na `main` e o Spark o encontra na próxima verificação.

## A chave de assinatura

- A chave privada é o secret `TOOLS_SIGNING_KEY` (Ed25519, PEM) do environment `signing`, que só workflows rodando a partir da `main` podem usar. O workflow a confere primeiro e para antes de compilar quando ela não corresponde à chave pública. Uma cópia fica
  guardada offline pelo mantenedor; ela nunca vai para o Git.
- A chave pública é [`keys/signing-key.pub.pem`](keys/signing-key.pub.pem) e está embutida no
  Spark. O script de assinatura recusa um secret que não corresponda a ela.
- Para trocar a chave, adicione primeiro a nova chave pública ao Spark (ele aceita uma lista),
  lance uma versão do Spark e só depois troque o secret e este arquivo.

## Licenças

Os scripts deste repositório estão sob a [Licença Apache 2.0](LICENSE). Os programas publicados nas
releases mantêm as próprias licenças (FFmpeg: LGPL 2.1 ou posterior), que vão anexadas a cada
release junto com o código-fonte exato a partir do qual foram compilados.

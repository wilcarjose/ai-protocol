<?php

declare(strict_types=1);

/*
|--------------------------------------------------------------------------
| Barandilla de arquitectura
|--------------------------------------------------------------------------
|
| Las capas de `.ai/rules/arquitectura.md` que se pueden comprobar sobre el
| código, con el plugin de arquitectura de Pest, que lee el código como
| código. Nunca con expresiones regulares sobre el fuente
| (`.ai/WORKFLOW.md §Obediencia arquitectónica`).
|
| Es del kit `ai-protocol` y está protegido. Las reglas propias del proyecto
| van en `tests/Architecture/ProjectArchitectureTest.php`.
|
| Corre en su propio gate de `bin/verify.sh` («arquitectura») y sin base de
| datos. Un namespace que todavía no existe pasa sin comprobar nada: la regla
| empieza a morder con la primera clase. Las reglas miran el namespace, no la
| subcarpeta: una funcionalidad (`App\Actions\Listings`) cumple las de su capa.
|
| Una regla, un namespace y una expectativa: con varios namespaces, Pest da
| por buena la regla entera si uno no existe, y `->ignoring()` sólo vale
| para la última expectativa de la cadena.
|
| ⛔ Nada de añadir `->ignoring()`, `->exclude()` ni saltar un `arch()` para que
| algo pase (`.ai/RULES.md §Lista negra`). Las dos exclusiones de abajo son del
| kit y dicen por qué. Si una regla parece equivocada: STOP & ASK.
*/

// La lógica de negocio: las carpetas por tipo de `.ai/rules/arquitectura.md §Arquitectura objetivo`.
$businessLogic = ['App\Actions', 'App\Services', 'App\ValueObjects', 'App\Contracts', 'App\Data', 'App\Enums'];

// Lo que sólo conoce la capa HTTP. El cliente HTTP saliente (Illuminate\Http\Client) no lo es: lo usa la
// implementación de un contrato que llama a un servicio externo y captura su ConnectionException
// (.ai/rules/rendimiento.md §Rendimiento y resiliencia).
$httpLayer = ['App\Http', 'Illuminate\Http', 'Illuminate\Routing', 'Illuminate\Foundation\Http', 'request', 'response', 'redirect'];
$outgoingHttp = 'Illuminate\Http\Client';

// Las Actions que publica Laravel Fortify siguen su propio contrato (create(), sin final): son del framework.
$frameworkActions = 'App\Actions\Fortify';

arch('no quedan llamadas de depuración')
    ->expect(['dd', 'dump', 'ray', 'var_dump', 'die'])
    ->not->toBeUsed();

// El esqueleto de Laravel (modelos, providers, controlador base) no declara strict_types: entra en esta lista cuando
// una fase lo toque entero.
foreach (['App\Actions', 'App\ValueObjects', 'App\Contracts', 'App\Enums', 'App\Data'] as $layer) {
    arch("$layer usa strict_types")
        ->expect($layer)
        ->toUseStrictTypes()
        ->ignoring($frameworkActions);
}

// ── Capas ────────────────────────────────────────────────────────────────

foreach ($businessLogic as $layer) {
    arch("$layer no conoce la capa HTTP ni los controladores")
        ->expect($layer)
        ->not->toUse($httpLayer)
        ->ignoring([$outgoingHttp, $frameworkActions]);
}

arch('los modelos no dependen de la lógica de negocio ni de HTTP')
    ->expect('App\Models')
    ->not->toUse(['App\Actions', 'App\Services', ...$httpLayer])
    ->ignoring($outgoingHttp);

// ── Actions ──────────────────────────────────────────────────────────────

arch('las Actions son final')
    ->expect('App\Actions')
    ->classes()
    ->toBeFinal()
    ->ignoring($frameworkActions);

arch('las Actions son readonly')
    ->expect('App\Actions')
    ->classes()
    ->toBeReadonly()
    ->ignoring($frameworkActions);

arch('las Actions tienen handle()')
    ->expect('App\Actions')
    ->classes()
    ->toHaveMethod('handle')
    ->ignoring($frameworkActions);

arch('las Actions no tienen más métodos públicos que handle()')
    ->expect('App\Actions')
    ->classes()
    ->not->toHavePublicMethodsBesides(['__construct', 'handle'])
    ->ignoring($frameworkActions);

arch('las Actions no conocen la sesión ni el usuario autenticado')
    ->expect('App\Actions')
    ->not->toUse(['auth', 'session', 'Illuminate\Support\Facades\Auth', 'Illuminate\Support\Facades\Session'])
    ->ignoring($frameworkActions);

arch('las Actions no leen el entorno ni el reloj directamente')
    ->expect('App\Actions')
    ->not->toUse(['env', 'now', 'today'])
    ->ignoring($frameworkActions);

arch('las Actions no usan facades de infraestructura')
    ->expect('App\Actions')
    ->not->toUse([
        'Illuminate\Support\Facades\Http',
        'Illuminate\Support\Facades\Mail',
        'Illuminate\Support\Facades\Log',
        'Illuminate\Support\Facades\Cache',
    ])
    ->ignoring($frameworkActions);

// ── Value Objects ────────────────────────────────────────────────────────

arch('los Value Objects son final')
    ->expect('App\ValueObjects')
    ->classes()
    ->toBeFinal();

arch('los Value Objects son inmutables (readonly)')
    ->expect('App\ValueObjects')
    ->classes()
    ->toBeReadonly();

// ── Contratos y enums ────────────────────────────────────────────────────

arch('los contratos son interfaces')
    ->expect('App\Contracts')
    ->toBeInterfaces();

arch('los enums de estado son enums backed string')
    ->expect('App\Enums')
    ->toBeStringBackedEnums();

// ── Archivos de test ─────────────────────────────────────────────────────
// Sin funciones globales sin namespace ni clases nombradas en *Test.php (.ai/rules/tests.md §1):
// usa el lexer nativo de PHP (token_get_all), nunca regex sobre el código fuente.
test('los archivos *Test.php no declaran funciones globales sin namespace ni clases nombradas', function (): void {
    $testsRoot = dirname(__DIR__);
    $iterator = new RecursiveIteratorIterator(
        new RecursiveDirectoryIterator($testsRoot, FilesystemIterator::SKIP_DOTS),
    );
    $violations = [];

    foreach ($iterator as $file) {
        if (! $file->isFile() || ! str_ends_with($file->getFilename(), 'Test.php')) {
            continue;
        }

        $path = $file->getPathname();
        $relative = ltrim(substr($path, strlen($testsRoot)), DIRECTORY_SEPARATOR);
        $tokens = token_get_all((string) file_get_contents($path));
        $count = count($tokens);

        $inNamespace = false;
        $namespaceBraceDepth = null;
        $awaitingNamespaceEnd = false;
        $braceDepth = 0;
        $parenDepth = 0;
        $pendingTypeParenDepth = null;
        $typeBlockDepths = [];
        $prevSig = null;

        for ($i = 0; $i < $count; $i++) {
            $tok = $tokens[$i];

            if (is_string($tok)) {
                if ($tok === '(') {
                    $parenDepth++;
                } elseif ($tok === ')') {
                    $parenDepth--;
                } elseif ($tok === '{') {
                    if ($awaitingNamespaceEnd) {
                        $namespaceBraceDepth = $braceDepth;
                        $awaitingNamespaceEnd = false;
                    }
                    if ($pendingTypeParenDepth !== null && $parenDepth === $pendingTypeParenDepth) {
                        $typeBlockDepths[] = $braceDepth;
                        $pendingTypeParenDepth = null;
                    }
                    $braceDepth++;
                } elseif ($tok === '}') {
                    $braceDepth--;
                    if ($typeBlockDepths !== [] && end($typeBlockDepths) === $braceDepth) {
                        array_pop($typeBlockDepths);
                    }
                    if ($namespaceBraceDepth !== null && $braceDepth === $namespaceBraceDepth) {
                        $inNamespace = false;
                        $namespaceBraceDepth = null;
                    }
                } elseif ($tok === ';' && $awaitingNamespaceEnd) {
                    $awaitingNamespaceEnd = false;
                }
                $prevSig = $tok;

                continue;
            }

            [$id, $text] = $tok;
            if ($id === T_WHITESPACE || $id === T_COMMENT || $id === T_DOC_COMMENT) {
                continue;
            }

            if ($id === T_CURLY_OPEN || $id === T_DOLLAR_OPEN_CURLY_BRACES) {
                $braceDepth++;
                $prevSig = $id;

                continue;
            }

            // Siguiente token significativo (sin espacios ni comentarios).
            $next = null;
            for ($j = $i + 1; $j < $count; $j++) {
                $cand = $tokens[$j];
                if (is_array($cand) && ($cand[0] === T_WHITESPACE || $cand[0] === T_COMMENT || $cand[0] === T_DOC_COMMENT)) {
                    continue;
                }
                $next = $cand;
                break;
            }

            if ($id === T_NAMESPACE) {
                if (is_array($next) && ($next[0] === T_STRING || $next[0] === T_NAME_QUALIFIED)) {
                    $inNamespace = true;
                    $namespaceBraceDepth = null;
                    $awaitingNamespaceEnd = true;
                } elseif ($next === '{') {
                    $inNamespace = false;
                    $namespaceBraceDepth = null;
                    $awaitingNamespaceEnd = true;
                }
                $prevSig = $id;

                continue;
            }

            if ($id === T_CLASS || $id === T_INTERFACE || $id === T_TRAIT || $id === T_ENUM) {
                if ($prevSig !== T_DOUBLE_COLON) {
                    if ($prevSig !== T_NEW && is_array($next) && $next[0] === T_STRING) {
                        $violations[] = "tests/{$relative} declara {$text} {$next[1]} (muévela con namespace a tests/Support/)";
                    }
                    $pendingTypeParenDepth = $parenDepth;
                }
                $prevSig = $id;

                continue;
            }

            if ($id === T_FUNCTION && $typeBlockDepths === [] && ! $inNamespace) {
                $fnName = $next;
                if ($fnName === '&' || (is_array($fnName) && $fnName[1] === '&')) {
                    for ($j = $i + 1; $j < $count; $j++) {
                        $cand = $tokens[$j];
                        if ($cand === '&' || (is_array($cand) && ($cand[1] === '&' || $cand[0] === T_WHITESPACE || $cand[0] === T_COMMENT || $cand[0] === T_DOC_COMMENT))) {
                            continue;
                        }
                        $fnName = $cand;
                        break;
                    }
                }
                if (is_array($fnName) && $fnName[0] === T_STRING) {
                    $violations[] = "tests/{$relative} declara la función global {$fnName[1]}() sin namespace (usa closure local o tests/Support/)";
                }
            }

            $prevSig = $id;
        }
    }

    expect($violations)->toBeEmpty(implode("\n", $violations));
});

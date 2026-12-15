import { registerSW } from 'virtual:pwa-register';

/**
 * Atualizacao automatica do app (PWA).
 *
 * O service worker ja baixava a versao nova sozinho, mas a tela aberta
 * continuava na versao velha ate alguem fechar e abrir o app. No celular isso
 * quase nunca acontece: o app "dorme" em segundo plano e volta sem recarregar,
 * e a bipagem da expedicao ficou rodando codigo antigo.
 *
 * Aqui o app procura versao nova quando volta para a frente e a cada
 * 10 minutos. Com registerType 'autoUpdate', achou e ativou a versao nova,
 * o proprio registerSW recarrega a pagina.
 *
 * A procura e pulada enquanto alguem digita (campo com foco), para o
 * recarregamento nao apagar um formulario pela metade; ela volta na proxima.
 */

const INTERVALO_MS = 10 * 60 * 1000;

const alguemDigitando = () => {
    const el = document.activeElement;
    return !!el && (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA' || el.tagName === 'SELECT'
        || (el as HTMLElement).isContentEditable);
};

registerSW({
    immediate: true,
    onRegisteredSW(_url, registro) {
        if (!registro) return;
        const procurar = () => {
            if (!navigator.onLine || alguemDigitando()) return;
            registro.update().catch(() => { /* sem rede: tenta na proxima */ });
        };
        setInterval(procurar, INTERVALO_MS);
        document.addEventListener('visibilitychange', () => {
            if (document.visibilityState === 'visible') procurar();
        });
        window.addEventListener('focus', procurar);
    },
});

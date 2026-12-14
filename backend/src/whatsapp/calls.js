export class CallService {
  constructor() {
    this.reason = 'Chamadas estão desativadas nesta versão: baileys-voip é uma integração nova ainda não validada aqui, e o Safari iOS 9 não oferece WebRTC para a interface do iPod.';
  }

  getAvailability() {
    return { available: false, reason: this.reason };
  }

  async start() {
    return { supported: false, statusCode: 501, error: this.reason };
  }

  async end() {
    return { supported: false, statusCode: 501, error: 'Nenhuma chamada foi iniciada por esta versão.' };
  }
}

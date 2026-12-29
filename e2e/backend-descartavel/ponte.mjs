// Liga 127.0.0.1:<porta> ao soquete Unix do backend descartável. Só aceita conexão desta máquina.
import net from 'node:net';

const [, , porta, soquete] = process.argv;
net
  .createServer((cliente) => {
    const servidor = net.connect(soquete);
    cliente.pipe(servidor).pipe(cliente);
    const fechar = () => {
      cliente.destroy();
      servidor.destroy();
    };
    cliente.on('error', fechar);
    servidor.on('error', fechar);
  })
  .listen(Number(porta), '127.0.0.1');

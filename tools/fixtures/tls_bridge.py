#!/usr/bin/env python3
"""Test-only TLS terminator bound to loopback; no public listener or credentials."""
import argparse
import asyncio
import ssl

async def main(args):
    context=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.minimum_version=ssl.TLSVersion.TLSv1_2
    context.load_cert_chain(args.certificate,args.key)
    async def connection(reader,writer):
        upstream=None
        async def copy(source,destination):
            while chunk:=await source.read(32768):
                destination.write(chunk)
                await destination.drain()
        try:
            source,upstream=await asyncio.open_connection("127.0.0.1",args.upstream)
            tasks=[asyncio.create_task(copy(reader,upstream)),asyncio.create_task(copy(source,writer))]
            done,pending=await asyncio.wait(tasks,return_when=asyncio.FIRST_COMPLETED)
            for task in pending:task.cancel()
            await asyncio.gather(*tasks,return_exceptions=True)
        except (ConnectionError,OSError):pass
        finally:
            writer.close()
            if upstream is not None:upstream.close()
    server=await asyncio.start_server(connection,"127.0.0.1",args.port,ssl=context)
    print("READY",server.sockets[0].getsockname()[1],flush=True)
    async with server:await server.serve_forever()

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--port",type=int,required=True)
    parser.add_argument("--upstream",type=int,required=True)
    parser.add_argument("--certificate",required=True)
    parser.add_argument("--key",required=True)
    asyncio.run(main(parser.parse_args()))

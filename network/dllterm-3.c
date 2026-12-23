/*
 * Verify that a DLL which uses sockets can be unloaded, and that the sockets
 * are closed by its termination routine.
 *
 * Test it both without and with another reference to TCPIP32.DLL. Without the
 * reference, it is DosFreeModule() that failed. With the reference, it is
 * close() called by the termination routine that failed.
 */

#define INCL_DOS
#include <os2.h>

#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <process.h>
#include <stdio.h>
#include <string.h>

static int child( int hold )
{
    static int closed = 0;
    int ( *init )( int *, int * );
    int s[ 2 ];
    int i;
    void *h;

    if( hold )
    {
        char err[ 16 ];
        HMODULE hmod;

        if( DosLoadModule(( PSZ )err, sizeof( err ), ( PCSZ )"TCPIP32", &hmod ))
            return 1;
    }

    h = dlopen( "./dllterm3.dll", RTLD_NOW );
    if( h == NULL )
    {
        fprintf( stderr, "dlopen: %s\n", dlerror());
        return 1;
    }

    init = ( int (*)( int *, int * ))dlsym( h, "_init_test" );
    if( init == NULL || init( s, &closed ))
        return 1;

    if( dlclose( h ))
        return 2;

    if( closed != 2 )
        return 3;

    for( i = 0; i < 2; i++ )
    {
        errno = 0;
        if( fcntl( s[ i ], F_GETFD ) != -1 || errno != EBADF )
            return 4;
    }

    return 0;
}

int main( int argc, char *argv[])
{
    static const char *const results[] =
        {"succeeded", "could not run", "dlclose() failed",
         "close() failed in the termination routine", "sockets are still open"};
    int hold;
    int status;
    int errors = 0;

    if( argc == 2 )
        return child( !strcmp( argv[ 1 ], "hold"));

    printf("Testing if a DLL which uses sockets can be unloaded...\n");

    for( hold = 0; hold < 2; hold++ )
    {
        fflush( stdout );
        status = spawnlp( P_WAIT, argv[ 0 ], argv[ 0 ],
                          hold ? "hold" : "nohold", NULL );

        printf("%s: %s another reference to TCPIP32, %s (%d)\n",
               status ? "FAILED" : "PASSED", hold ? "with" : "without",
               status >= 0 && status <= 4 ? results[ status ] : "unknown",
               status );

        errors += status != 0;
    }

    return !!errors;
}

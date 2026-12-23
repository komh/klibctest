/*
 * Verify that creating or duplicating a socket in a termination routine of a DLL
 * fails without a trap when a process exits.
 *
 * The termination routine of a DLL runs after the exit list handler of LIBC
 * when a process exits. The child reports from there via a pipe, because it
 * exits with 0 even if the termination routine traps.
 */

#include <dlfcn.h>
#include <fcntl.h>
#include <process.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

static int child( int fd )
{
    int ( *init )( int );
    void *h;

    h = dlopen( "./dllterm2.dll", RTLD_NOW );
    if( h == NULL )
    {
        fprintf( stderr, "dlopen: %s\n", dlerror());
        return 1;
    }

    init = ( int (*)( int ))dlsym( h, "_init_test" );

    /* Do not call dlclose() */
    return init == NULL || init( fd );
}

int main( int argc, char *argv[])
{
    char fdstr[ 12 ];
    char result = 0;
    int p[ 2 ];
    int status;
    int failed;

    if( argc == 2 )
        return child( atoi( argv[ 1 ]));

    printf("Testing if socket() and dup() fail in a DLL termination routine on exit...\n");
    fflush( stdout );

    if( pipe( p ) == -1 )
    {
        perror("pipe");
        return 1;
    }

    fcntl( p[ 0 ], F_SETFD, FD_CLOEXEC );
    snprintf( fdstr, sizeof( fdstr ), "%d", p[ 1 ]);

    status = spawnlp( P_WAIT, argv[ 0 ], argv[ 0 ], fdstr, NULL );
    close( p[ 1 ]);

    /* Nothing is written if the termination routine traps */
    if( read( p[ 0 ], &result, 1 ) != 1 )
        result = 'T';
    close( p[ 0 ]);

    failed = status != 0 || result != 'P';
    printf("%s: child status = %d, termination routine %s\n",
           failed ? "FAILED" : "PASSED", status,
           result == 'P' ? "succeeded" :
           result == 'T' ? "did not finish" : "got an unexpected result");

    return failed;
}

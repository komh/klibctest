#include <sys/types.h>
#include <sys/socket.h>
#include <unistd.h>

static int *closed;
static int s[ 2 ];

__declspec(dllexport) int init_test( int fds[ 2 ], int *pclosed )
{
    if( socketpair( AF_UNIX, SOCK_STREAM, 0, s ) == -1 )
        return -1;

    fds[ 0 ] = s[ 0 ];
    fds[ 1 ] = s[ 1 ];
    closed = pclosed;

    return 0;
}

static void __attribute__((destructor)) term( void )
{
    if( closed == NULL )
        return;

    *closed += close( s[ 0 ]) == 0;
    *closed += close( s[ 1 ]) == 0;
}

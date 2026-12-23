#include <sys/types.h>
#include <sys/socket.h>
#include <unistd.h>

static int report = -1;
static int s[ 2 ];

__declspec(dllexport) int init_test( int fd )
{
    if( socketpair( AF_UNIX, SOCK_STREAM, 0, s ) == -1 )
        return -1;

    report = fd;

    return 0;
}

static void __attribute__((destructor)) term( void )
{
    int rc;

    if( report == -1 )
        return;

    rc = close( s[ 0 ]);
    rc |= close( s[ 1 ]);

    write( report, rc == 0 ? "P" : "F", 1 );
}

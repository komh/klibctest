#include <sys/types.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <errno.h>
#include <unistd.h>

static int report = -1;
static int s;

__declspec(dllexport) int init_test( int fd )
{
    s = socket( AF_INET, SOCK_DGRAM, 0 );
    if( s == -1 )
        return -1;

    report = fd;

    return 0;
}

static void __attribute__((destructor)) term( void )
{
    int ok;

    if( report == -1 )
        return;

    errno = 0;
    ok = socket( AF_INET, SOCK_DGRAM, 0 ) == -1 && errno == EBADF;

    errno = 0;
    ok = dup( s ) == -1 && errno == EBADF && ok;

    write( report, ok ? "P" : "F", 1 );
}
